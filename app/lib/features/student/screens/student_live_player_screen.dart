import 'dart:async';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:profexcellent/common/data/app_data.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/live/live_whiteboard_painter.dart';
import 'package:profexcellent/features/student/services/live_chat_service.dart';
import 'package:profexcellent/features/student/services/student_live_service.dart';
import 'package:profexcellent/features/student/widgets/live_chat_message.dart';
import 'package:profexcellent/locator.dart';
import 'package:provider/provider.dart';

enum _MainViewMode { video, whiteboard, document }

/// Full-screen Agora audience player + live chat / whiteboard / document follow.
class StudentLivePlayerScreen extends StatefulWidget {
  const StudentLivePlayerScreen({
    super.key,
    required this.sessionId,
    this.subjectLabel = '',
    this.teacherName = '',
    this.title = '',
  });

  final int sessionId;
  final String subjectLabel;
  final String teacherName;
  final String title;

  @override
  State<StudentLivePlayerScreen> createState() =>
      _StudentLivePlayerScreenState();
}

class _StudentLivePlayerScreenState extends State<StudentLivePlayerScreen> {
  final StudentLiveService _liveService = locator<StudentLiveService>();
  final LiveChatService _chatService = LiveChatService();
  final TextEditingController _chatInput = TextEditingController();

  RtcEngine? _engine;
  StreamSubscription<Map<String, dynamic>>? _chatSub;
  Timer? _clock;

  bool _busy = true;
  String? _errorText;

  String _token = '';
  String _channel = '';
  int _uid = 0;
  String _appId = '';

  String _subject = '';
  String _teacher = '';
  String _sessionTitle = '';

  int? _remoteUid;
  bool _remoteVideoMuted = false;

  _MainViewMode _mode = _MainViewMode.video;
  final List<LiveBoardStroke> _strokes = [];
  String? _docUrl;
  int _docPageIndex = 0;

  final List<LiveChatMessage> _chatMessages = [];
  bool _chatExpanded = true;
  int _elapsedSec = 0;
  DateTime? _joinedAt;

  @override
  void initState() {
    super.initState();
    _subject = widget.subjectLabel;
    _teacher = widget.teacherName;
    _sessionTitle = widget.title;
    _chatSub = _chatService.events.listen(_onWs);
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    if (widget.sessionId < 1) {
      setState(() {
        _busy = false;
        _errorText = 'Invalid session';
      });
      return;
    }

    try {
      final c = await Connectivity().checkConnectivity();
      if (c.contains(ConnectivityResult.none)) {
        setState(() {
          _busy = false;
          _errorText = 'No internet connection';
        });
        return;
      }

      final join = await _liveService.joinSession(widget.sessionId);
      _token = '${join['token'] ?? ''}';
      _channel = '${join['channel'] ?? ''}'.trim();
      _appId = '${join['app_id'] ?? ''}'.trim();
      _uid = (join['uid'] as num?)?.toInt() ?? 0;
      if ('${join['subject'] ?? ''}'.trim().isNotEmpty) {
        _subject = '${join['subject']}'.trim();
      }
      if ('${join['teacher_name'] ?? ''}'.trim().isNotEmpty) {
        _teacher = '${join['teacher_name']}'.trim();
      }
      if ('${join['title'] ?? ''}'.trim().isNotEmpty) {
        _sessionTitle = '${join['title']}'.trim();
      }

      if (_token.isEmpty || _channel.isEmpty || _appId.isEmpty) {
        setState(() {
          _busy = false;
          _errorText = 'Live stream unavailable';
        });
        return;
      }

      await _initAgora();
      final jwt = await AppData.getAccessToken();
      await _chatService.connect(streamKey: _channel, accessToken: jwt);

      _joinedAt = DateTime.now();
      _clock = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || _joinedAt == null) return;
        setState(() {
          _elapsedSec = DateTime.now().difference(_joinedAt!).inSeconds;
        });
      });

      setState(() => _busy = false);
    } catch (e) {
      setState(() {
        _busy = false;
        _errorText = e.toString();
      });
    }
  }

  Future<void> _initAgora() async {
    final engine = createAgoraRtcEngine();
    await engine.initialize(RtcEngineContext(appId: _appId));
    await engine.enableVideo();
    await engine.setChannelProfile(
      ChannelProfileType.channelProfileLiveBroadcasting,
    );
    await engine.setClientRole(role: ClientRoleType.clientRoleAudience);

    engine.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (RtcConnection connection, int elapsed) {},
        onUserJoined: (RtcConnection connection, int remoteUid, int elapsed) {
          if (!mounted) return;
          setState(() => _remoteUid = remoteUid);
        },
        onUserMuteVideo: (RtcConnection connection, int remoteUid, bool muted) {
          if (!mounted) return;
          setState(() => _remoteVideoMuted = muted);
        },
        onLeaveChannel: (RtcConnection connection, RtcStats stats) {},
        onError: (ErrorCodeType err, String msg) {},
      ),
    );

    await engine.joinChannel(
      token: _token,
      channelId: _channel,
      uid: _uid,
      options: const ChannelMediaOptions(),
    );

    _engine = engine;
  }

  void _onWs(Map<String, dynamic> event) {
    if (!mounted) return;
    final type = '${event['type'] ?? ''}';
    switch (type) {
      case 'history':
        final list = event['messages'];
        if (list is List) {
          setState(() {
            _chatMessages
              ..clear()
              ..addAll(
                list
                    .whereType<Map>()
                    .map((e) => LiveChatMessage.fromMap(
                        Map<String, dynamic>.from(e))),
              );
          });
        }
        break;
      case 'chat_message':
        setState(() {
          _chatMessages.add(LiveChatMessage.fromMap(event));
          if (_chatMessages.length > 160) {
            _chatMessages.removeRange(0, _chatMessages.length - 160);
          }
        });
        break;
      case 'delete_message':
        final id = '${event['message_id'] ?? ''}';
        if (id.isNotEmpty) {
          setState(() => _chatMessages.removeWhere((m) => m.id == id));
        }
        break;
      case 'whiteboard_stroke':
        final raw = event['stroke'];
        if (raw is Map) {
          final s =
              LiveBoardStroke.tryParse(Map<String, dynamic>.from(raw));
          if (s != null) {
            setState(() {
              _mode = _MainViewMode.whiteboard;
              _strokes.add(s);
            });
          }
        }
        break;
      case 'whiteboard_clear':
        setState(() {
          _strokes.clear();
        });
        break;
      case 'document_page':
        final url = '${event['image_url'] ?? ''}'.trim();
        final pi = (event['page_index'] as num?)?.toInt() ?? 0;
        setState(() {
          _mode = _MainViewMode.document;
          _docUrl = url.isNotEmpty ? url : _docUrl;
          _docPageIndex = pi;
        });
        break;
      case 'document_navigate':
        final pi = (event['page_index'] as num?)?.toInt();
        if (pi != null) {
          setState(() => _docPageIndex = pi);
        }
        break;
      case 'video_mode':
        setState(() {
          _mode = _MainViewMode.video;
          _docUrl = null;
        });
        break;
      case 'session_ended':
        _onSessionEnded();
        break;
      default:
        break;
    }
  }

  Future<void> _onSessionEnded() async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Class has ended'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (mounted) await _leave();
  }

  Future<void> _leave() async {
    _clock?.cancel();
    await _chatSub?.cancel();
    await _chatService.disconnect();
    try {
      await _engine?.leaveChannel();
      await _engine?.release();
    } catch (_) {}
    _engine = null;
    if (mounted) context.pop();
  }

  void _sendChat() {
    final text = _chatInput.text.trim();
    if (text.isEmpty) return;
    _chatService.sendMessage(text);
    _chatInput.clear();
  }

  void _raiseHand() {
    final auth = context.read<AuthProvider>().user;
    final name = auth?.name.trim().isNotEmpty == true
        ? auth!.name.trim()
        : 'Student';
    _chatService.sendRaiseHand(name);
  }

  String _fmtClock(int s) {
    final m = s ~/ 60;
    final r = s % 60;
    return '${m.toString().padLeft(2, '0')}:${r.toString().padLeft(2, '0')}';
  }

  bool _isTeacherBubble(String role) {
    final r = role.toLowerCase();
    return r == 'teacher' ||
        r == 'prof' ||
        r == 'admin' ||
        r == 'school_admin';
  }

  Widget _mainPane(BoxConstraints box) {
    switch (_mode) {
      case _MainViewMode.whiteboard:
        return Container(
          color: const Color(0xFFFAFAFA),
          alignment: Alignment.center,
          child: AbsorbPointer(
            child: CustomPaint(
              painter: LiveWhiteboardPainter(strokes: List.of(_strokes)),
              child: SizedBox(width: box.maxWidth, height: box.maxHeight),
            ),
          ),
        );
      case _MainViewMode.document:
        final url = _docUrl;
        if (url == null || url.isEmpty) {
          return const Center(
            child: Icon(Icons.description_outlined,
                size: 64, color: Colors.white54),
          );
        }
        return Stack(
          fit: StackFit.expand,
          children: [
            Container(
              color: Colors.black,
              alignment: Alignment.center,
              child: CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.contain,
                placeholder: (_, __) =>
                    const CircularProgressIndicator(color: Colors.white54),
                errorWidget: (_, __, ___) => const Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white54),
              ),
            ),
            Positioned(
              left: 12,
              bottom: 12,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Text(
                    'Page ${_docPageIndex + 1}',
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ),
              ),
            ),
          ],
        );
      case _MainViewMode.video:
        if (_remoteUid != null &&
            !_remoteVideoMuted &&
            _engine != null &&
            !_busy) {
          return Container(
            color: Colors.black,
            child: AgoraVideoView(
              controller: VideoViewController.remote(
                rtcEngine: _engine!,
                canvas: VideoCanvas(uid: _remoteUid),
                connection: const RtcConnection(),
              ),
            ),
          );
        }
        final initials = _teacher.isNotEmpty
            ? _teacher
                .split(RegExp(r'\s+'))
                .where((w) => w.isNotEmpty)
                .take(2)
                .map((w) => w[0].toUpperCase())
                .join()
            : '?';
        return Container(
          color: const Color(0xFF4C1D95),
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 52,
                backgroundColor: Colors.white24,
                child: Text(
                  initials,
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Audio only',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
    }
  }

  Widget _chatPanel(double width, AuthProvider auth) {
    final uid = int.tryParse(auth.user?.id ?? '') ?? 0;
    return Material(
      color: Colors.grey.shade900.withValues(alpha: 0.92),
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Chat',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Collapse',
                    onPressed: () =>
                        setState(() => _chatExpanded = !_chatExpanded),
                    icon: Icon(
                      _chatExpanded
                          ? Icons.chevron_right
                          : Icons.chevron_left,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Colors.white24),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(10),
                itemCount: _chatMessages.length,
                itemBuilder: (_, i) {
                  final m = _chatMessages[i];
                  final mine = m.userId == uid;
                  final teacherBubble = _isTeacherBubble(m.role);
                  final align =
                      mine ? Alignment.centerRight : Alignment.centerLeft;
                  final bg = mine
                      ? const Color(0xFF7C3AED)
                      : (teacherBubble
                          ? Colors.white24
                          : Colors.grey.shade700);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Align(
                      alignment: align,
                      child: Container(
                        constraints:
                            BoxConstraints(maxWidth: width > 40 ? width - 24 : 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.username,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              m.message,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _chatInput,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        hintText: 'Message…',
                        hintStyle: TextStyle(color: Colors.white54),
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => _sendChat(),
                    ),
                  ),
                  IconButton(
                    onPressed: _sendChat,
                    icon: const Icon(Icons.send, color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openMobileChat(AuthProvider auth) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.55,
        minChildSize: 0.35,
        maxChildSize: 0.92,
        builder: (_, __) => ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          child: _chatPanel(MediaQuery.sizeOf(ctx).width - 24, auth),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _clock?.cancel();
    _chatSub?.cancel();
    _chatInput.dispose();
    unawaited(_chatService.disconnect());
    unawaited(_engine?.leaveChannel());
    unawaited(_engine?.release());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final wide = MediaQuery.sizeOf(context).width >= 720;

    if (_busy) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_errorText != null) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _errorText!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => context.pop(),
                  child: const Text('Go back'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, bc) {
                  final chatW = _chatExpanded ? 260.0 : 44.0;
                  if (wide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: _mainPane(bc)),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          width: chatW,
                          child: _chatExpanded
                              ? _chatPanel(chatW, auth)
                              : Align(
                                  alignment: Alignment.topCenter,
                                  child: IconButton(
                                    tooltip: 'Chat',
                                    onPressed: () => setState(
                                        () => _chatExpanded = true),
                                    icon: const Icon(Icons.chat_bubble_outline,
                                        color: Colors.white),
                                  ),
                                ),
                        ),
                      ],
                    );
                  }
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      _mainPane(bc),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: IconButton.filledTonal(
                          onPressed: () => _openMobileChat(auth),
                          icon: const Icon(Icons.chat_bubble_outline),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.grey.shade900,
                border: Border(
                  top: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _subject.isNotEmpty ? _subject : _sessionTitle,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (_teacher.isNotEmpty)
                          Text(
                            _teacher,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  Text(
                    _fmtClock(_elapsedSec),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Raise hand',
                    onPressed: _raiseHand,
                    icon: const Icon(Icons.back_hand_outlined,
                        color: Colors.white),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: Colors.red),
                    onPressed: _leave,
                    child: const Text('Leave'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
