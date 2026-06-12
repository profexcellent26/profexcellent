import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import 'package:profexcellent/common/data/app_data.dart';
import 'package:profexcellent/features/admin/admin_v2/live_courses/data/repositories/live_course_repository.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/student/widgets/live_chat_message.dart';
import 'package:profexcellent/features/student/services/live_chat_service.dart';
import 'package:profexcellent/locator.dart';

/// HLS live session (full screen). URL comes from signed playback endpoint.
class StudentHlsLivePlayerScreen extends StatefulWidget {
  const StudentHlsLivePlayerScreen({super.key, required this.courseId});
  final String courseId;

  @override
  State<StudentHlsLivePlayerScreen> createState() =>
      _StudentHlsLivePlayerScreenState();
}

class _StudentHlsLivePlayerScreenState extends State<StudentHlsLivePlayerScreen> {
  final _repo = locator<LiveCourseRepository>();
  final LiveChatService _chatService = LiveChatService();
  final TextEditingController _chatInput = TextEditingController();
  VideoPlayerController? _player;
  StreamSubscription<Map<String, dynamic>>? _chatSub;
  bool _busy = true;
  String? _errorKey;
  String _title = '';
  String _streamKey = '';
  bool _chatReady = false;
  final List<LiveChatMessage> _chatMessages = [];

  Future<void> _init() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) {
      setState(() {
        _busy = false;
        _errorKey = 'app.error.generic';
      });
      return;
    }

    try {
      final c = await Connectivity().checkConnectivity();
      if (c.contains(ConnectivityResult.none)) {
        setState(() {
          _busy = false;
          _errorKey = 'live.player.error.no_internet';
        });
        return;
      }

      final detail = await _repo.getLiveCourseById(widget.courseId);
      final raw = detail['live_course'];
      if (raw is! Map) {
        setState(() {
          _busy = false;
          _errorKey = 'app.error.server';
        });
        return;
      }
      final course = Map<String, dynamic>.from(raw);
      _title = '${course['title'] ?? ''}';
      _streamKey =
          '${course['stream_key'] ?? course['channel_name'] ?? ''}'.trim();

      final signed = await _repo.getSignedPlayback(widget.courseId);
      final playbackUrl =
          '${signed['signed_playback_url'] ?? signed['playback_url'] ?? ''}'
              .trim();
      if (playbackUrl.isEmpty) {
        setState(() {
          _busy = false;
          _errorKey = 'live.player.error.offline';
        });
        return;
      }

      final controller = VideoPlayerController.networkUrl(
        Uri.parse(playbackUrl),
      );
      await controller.initialize();
      await controller.setLooping(true);
      await controller.play();
      _player = controller;

      if (_streamKey.isNotEmpty) {
        final token = await AppData.getAccessToken();
        await _chatService.connect(streamKey: _streamKey, accessToken: token);
      }

      setState(() => _busy = false);
    } catch (_) {
      setState(() {
        _busy = false;
        _errorKey = 'live.player.error.offline';
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _chatSub = _chatService.events.listen(_onChatEvent);
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  void _onChatEvent(Map<String, dynamic> event) {
    final type = '${event['type'] ?? ''}';
    if (!mounted) return;
    if (type == 'connected') {
      setState(() => _chatReady = true);
      return;
    }
    if (type == 'history') {
      final list = event['messages'];
      if (list is List) {
        setState(() {
          _chatMessages
            ..clear()
            ..addAll(
              list
                  .whereType<Map>()
                  .map((e) => LiveChatMessage.fromMap(Map<String, dynamic>.from(e))),
            );
        });
      }
      return;
    }
    if (type == 'chat_message') {
      setState(() {
        _chatMessages.add(LiveChatMessage.fromMap(event));
        if (_chatMessages.length > 120) {
          _chatMessages.removeRange(0, _chatMessages.length - 120);
        }
      });
      return;
    }
    if (type == 'delete_message') {
      final id = '${event['message_id'] ?? ''}';
      if (id.isNotEmpty) {
        setState(() => _chatMessages.removeWhere((m) => m.id == id));
      }
    }
  }

  @override
  void dispose() {
    _chatSub?.cancel();
    _chatInput.dispose();
    _chatService.dispose();
    _player?.dispose();
    super.dispose();
  }

  void _sendChat() {
    final text = _chatInput.text.trim();
    if (text.isEmpty) return;
    _chatService.sendMessage(text);
    _chatInput.clear();
  }

  Widget _buildChatPanel() {
    final auth = context.read<AuthProvider>().user;
    return Container(
      width: 340,
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.68),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Row(
              children: [
                const Icon(Icons.chat_bubble_outline,
                    color: Colors.white70, size: 16),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Live Chat',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                ),
                if (_chatReady)
                  const Icon(Icons.circle, color: Colors.greenAccent, size: 10)
                else
                  const Icon(Icons.circle, color: Colors.orangeAccent, size: 10),
              ],
            ),
          ),
          const Divider(height: 1, color: Colors.white24),
          Expanded(
            child: ListView.builder(
              reverse: false,
              padding: const EdgeInsets.all(10),
              itemCount: _chatMessages.length,
              itemBuilder: (_, i) {
                final m = _chatMessages[i];
                final mine = auth != null && int.tryParse(auth.id) == m.userId;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Align(
                    alignment:
                        mine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 7),
                      constraints: const BoxConstraints(maxWidth: 300),
                      decoration: BoxDecoration(
                        color: mine ? const Color(0xFF2F80ED) : Colors.white12,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.username,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w600,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 2),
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
          const Divider(height: 1, color: Colors.white24),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _chatInput,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      hintText: 'Type a message...',
                      hintStyle: TextStyle(color: Colors.white54),
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _sendChat(),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  onPressed: _sendChat,
                  icon: const Icon(Icons.send, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_busy)
            const Center(child: CircularProgressIndicator())
          else if (_errorKey != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _errorKey!.tr(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () {
                        setState(() {
                          _busy = true;
                          _errorKey = null;
                        });
                        _init();
                      },
                      child: Text('app.retry'.tr()),
                    ),
                  ],
                ),
              ),
            )
          else if (_player != null && _player!.value.isInitialized)
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: _player!.value.size.width,
                height: _player!.value.size.height,
                child: VideoPlayer(_player!),
              ),
            )
          else
            Center(
              child: Text(
                'live.player.waiting'.tr(),
                style: const TextStyle(color: Colors.white),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: SafeArea(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withValues(alpha: 0.65),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'live.player.live_badge'.tr(),
                            style: const TextStyle(
                              color: Color(0xFFFF6B6B),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.pop(),
                      child: Text(
                        'live.player.leave'.tr(),
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (!_busy && _errorKey == null)
            Positioned(
              top: 68,
              right: 0,
              bottom: 0,
              child: SafeArea(
                child: _buildChatPanel(),
              ),
            ),
        ],
      ),
    );
  }
}

typedef LivePlayerScreen = StudentHlsLivePlayerScreen;
