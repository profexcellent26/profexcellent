import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../config/environment.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../auth/auth_controller.dart';
import 'tools/calculator_widget.dart';
import 'tools/document_reader_widget.dart';
import 'tools/whiteboard_host_controller.dart';
import 'tools/whiteboard_widget.dart';

enum _WorkspaceMainTool { whiteboard, document }

/// Resolved session metadata for [LiveWorkspaceScreen].
/// `demo-session` is a built-in offline route for testing tools without a real live session.
class LiveWorkspaceSession {
  const LiveWorkspaceSession({
    required this.title,
    required this.subtitle,
    required this.students,
    this.isDemo = false,
  });

  final String title;
  final String subtitle;
  final List<String> students;
  final bool isDemo;

  factory LiveWorkspaceSession.resolve(String sessionId) {
    if (sessionId == 'demo-session') {
      return const LiveWorkspaceSession(
        title: 'Offline workspace',
        subtitle: 'Tools preview (no live session)',
        students: [],
        isDemo: true,
      );
    }
    final sid = sessionId.trim().isEmpty ? 'unknown' : sessionId;
    return LiveWorkspaceSession(
      title: sid == 'new' ? 'New live class' : 'Session $sid',
      subtitle: 'Live session',
      students: const [],
      isDemo: false,
    );
  }
}

class LiveWorkspaceScreen extends StatefulWidget {
  const LiveWorkspaceScreen({super.key, required this.sessionId});

  final String sessionId;

  @override
  State<LiveWorkspaceScreen> createState() => _LiveWorkspaceScreenState();
}

class _LiveWorkspaceScreenState extends State<LiveWorkspaceScreen> {
  _WorkspaceMainTool _main = _WorkspaceMainTool.whiteboard;
  bool _annotateDoc = false;
  bool _calcOpen = true;
  bool _calcMin = false;
  Offset _calcOffset = const Offset(24, 120);

  late DateTime _started;
  late Timer _tick;
  Duration _elapsed = Duration.zero;

  final List<_ChatMsg> _chat = [
    _ChatMsg(false, 'Teacher', 'Hello everyone.'),
    _ChatMsg(true, 'Student', 'Hi'),
  ];
  final TextEditingController _chatCtrl = TextEditingController();

  WebSocketChannel? _ws;
  StreamSubscription<dynamic>? _wsSub;
  final StreamController<Map<String, dynamic>> _whiteboardIn = StreamController<Map<String, dynamic>>.broadcast();
  bool _wsConnected = false;

  late final LiveWorkspaceSession _session = LiveWorkspaceSession.resolve(widget.sessionId);
  final WhiteboardHostController _whiteboardHost = WhiteboardHostController();

  @override
  void initState() {
    super.initState();
    _started = DateTime.now();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _elapsed = DateTime.now().difference(_started));
    });
    _connectWebSocket();
  }

  @override
  void dispose() {
    _tick.cancel();
    _chatCtrl.dispose();
    _wsSub?.cancel();
    _ws?.sink.close();
    _whiteboardIn.close();
    super.dispose();
  }

  /// Opens a chat WS connection if a token is available, joining a stream-keyed
  /// room for `widget.sessionId`. Whiteboard events are routed through the
  /// existing chat socket so the teacher panel only needs one connection.
  void _connectWebSocket() {
    if (_session.isDemo) return;
    final token = authSessionRef.token;
    if (token == null || token.isEmpty) return;
    final base = Environment.wsBaseUrl;
    final streamKey = 'live-${widget.sessionId}';
    final uri = Uri.parse('$base/?token=$token&stream_key=$streamKey');
    try {
      final ch = WebSocketChannel.connect(uri);
      _ws = ch;
      _wsSub = ch.stream.listen(
        _onWsMessage,
        onError: (Object err) => debugPrint('[live ws] error $err'),
        onDone: () {
          if (!mounted) return;
          setState(() => _wsConnected = false);
        },
      );
      setState(() => _wsConnected = true);
    } catch (e) {
      debugPrint('[live ws] connect failed: $e');
    }
  }

  void _onWsMessage(dynamic raw) {
    if (raw is! String) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;
      final type = decoded['type'];
      if (type == 'whiteboard_stroke' || type == 'whiteboard_clear') {
        _whiteboardIn.add(decoded);
      } else if (type == 'chat_message') {
        final me = decoded['sender_role'] == 'teacher' || decoded['is_teacher'] == true;
        setState(() => _chat.add(_ChatMsg(me, (decoded['username'] as String?) ?? '?', (decoded['message'] as String?) ?? '')));
      }
    } catch (_) {
      // ignore malformed payloads
    }
  }

  void _publishWhiteboardStroke(Map<String, dynamic> stroke) {
    final ws = _ws;
    if (ws == null || !_wsConnected) return;
    ws.sink.add(jsonEncode({
      'type': 'whiteboard_stroke',
      'session_id': widget.sessionId,
      'stroke': stroke,
    }));
  }

  void _publishWhiteboardClear() {
    final ws = _ws;
    if (ws == null || !_wsConnected) return;
    ws.sink.add(jsonEncode({
      'type': 'whiteboard_clear',
      'session_id': widget.sessionId,
    }));
  }

  String _fmtDur(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Future<void> _endClass() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('End class?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.dangerFg),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('End'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) context.go('/live');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _topBar(context),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
                      child: ClipRRect(
                        borderRadius: AppDecorations.cardRadius,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned.fill(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: _main == _WorkspaceMainTool.whiteboard
                                    ? Padding(
                                        padding: const EdgeInsets.all(8),
                                        child: WhiteboardWidget(
                                          hostController: _whiteboardHost,
                                          onStrokesJsonChanged: (j) => debugPrint('WB ${j.length}'),
                                          onStrokeCompleted: _publishWhiteboardStroke,
                                          onClear: _publishWhiteboardClear,
                                          incoming: _whiteboardIn.stream,
                                        ),
                                      )
                                    : DocumentReaderWidget(
                                        annotateMode: _annotateDoc,
                                        onAnnotateModeChanged: (v) => setState(() => _annotateDoc = v),
                                      ),
                              ),
                            ),
                            if (_calcOpen)
                              Positioned(
                                left: _calcOffset.dx,
                                top: _calcOffset.dy,
                                child: GestureDetector(
                                  onPanUpdate: (d) => setState(() => _calcOffset += d.delta),
                                  child: CalculatorPanel(
                                    minimized: _calcMin,
                                    onMinimizeToggle: () => setState(() => _calcMin = !_calcMin),
                                    onClose: () => setState(() => _calcOpen = false),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 280,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(6, 8, 12, 8),
                      child: _RightPanel(
                        students: _session.students,
                        chat: _chat,
                        controller: _chatCtrl,
                        onSend: () {
                          final t = _chatCtrl.text.trim();
                          if (t.isEmpty) return;
                          setState(() {
                            _chat.add(_ChatMsg(true, 'You', t));
                            _chatCtrl.clear();
                          });
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _bottomBar(context),
          ],
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Icon(Icons.fiber_manual_record, color: AppColors.dangerFg, size: 14),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(_session.title, style: AppTextStyles.body(context).copyWith(fontWeight: FontWeight.w600)),
                Text(_session.subtitle, style: AppTextStyles.muted(context)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${_session.students.length} students',
                style: AppTextStyles.small(context).copyWith(fontWeight: FontWeight.w500),
              ),
              Text(
                _fmtDur(_elapsed),
                style: AppTextStyles.body(context).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ],
          ),
          if (_main == _WorkspaceMainTool.whiteboard)
            PopupMenuButton<String>(
              tooltip: 'Export board',
              icon: const Icon(Icons.download_outlined),
              onSelected: (value) async {
                switch (value) {
                  case 'png':
                    await _whiteboardHost.exportCurrentPagePng();
                  case 'pdf':
                    await _whiteboardHost.exportAllPagesPdf();
                  case 'share':
                    await _whiteboardHost.shareWithStudents();
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'png', child: Text('Export as PNG')),
                PopupMenuItem(value: 'pdf', child: Text('Export all pages as PDF')),
                PopupMenuItem(value: 'share', child: Text('Share with students')),
              ],
            ),
        ],
      ),
    );
  }

  Widget _bottomBar(BuildContext context) {
    Widget chip(String label, IconData icon, bool on, VoidCallback onTap) {
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: on ? AppColors.primary : AppColors.textSecondary),
              const SizedBox(width: 6),
              Text(label),
            ],
          ),
          selected: on,
          onSelected: (_) => onTap(),
          selectedColor: AppColors.primarySoft,
          labelStyle: TextStyle(color: on ? AppColors.primary : AppColors.textPrimary, fontSize: 13),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          chip('Whiteboard', Icons.draw_outlined, _main == _WorkspaceMainTool.whiteboard,
              () => setState(() => _main = _WorkspaceMainTool.whiteboard)),
          chip('Import doc', Icons.description_outlined, _main == _WorkspaceMainTool.document,
              () => setState(() => _main = _WorkspaceMainTool.document)),
          FilterChip(
            label: const Text('Calculator'),
            selected: _calcOpen,
            onSelected: (v) => setState(() {
              _calcOpen = v;
              if (v) _calcMin = false;
            }),
          ),
          const Spacer(),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.dangerFg, foregroundColor: Colors.white),
            onPressed: _endClass,
            icon: const Icon(Icons.call_end, size: 16),
            label: const Text('End class'),
          ),
        ],
      ),
    );
  }
}

class _ChatMsg {
  _ChatMsg(this.me, this.sender, this.text);
  final bool me;
  final String sender;
  final String text;
}

class _RightPanel extends StatelessWidget {
  const _RightPanel({
    required this.students,
    required this.chat,
    required this.controller,
    required this.onSend,
  });

  final List<String> students;
  final List<_ChatMsg> chat;
  final TextEditingController controller;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppDecorations.cardRadius,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 120,
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: const Center(child: Text('Agora video (stub)', style: TextStyle(color: AppColors.textMuted, fontSize: 12))),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text('Students', style: AppTextStyles.small(context).copyWith(fontWeight: FontWeight.w600)),
          ),
          SizedBox(
            height: 140,
            child: ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: students.length,
              itemBuilder: (_, i) => ListTile(
                dense: true,
                leading: CircleAvatar(
                  radius: 14,
                  backgroundColor: AppColors.primarySoft,
                  child: Text(students[i].characters.first),
                ),
                title: Text(students[i], style: const TextStyle(fontSize: 13)),
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text('Chat', style: AppTextStyles.small(context).copyWith(fontWeight: FontWeight.w600)),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: chat.length,
              itemBuilder: (_, i) {
                final m = chat[i];
                final align = m.me ? Alignment.centerRight : Alignment.centerLeft;
                final bg = m.me ? AppColors.primary : AppColors.background;
                final fg = m.me ? Colors.white : AppColors.textPrimary;
                return Align(
                  alignment: align,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    constraints: const BoxConstraints(maxWidth: 220),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(10),
                      border: m.me ? null : Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.sender, style: TextStyle(fontSize: 10, color: m.me ? Colors.white70 : AppColors.textMuted)),
                        Text(m.text, style: TextStyle(fontSize: 12, color: fg)),
                      ],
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
                IconButton(icon: const Icon(Icons.attach_file, size: 18), onPressed: () {}),
                Expanded(
                  child: TextField(
                    controller: controller,
                    decoration: const InputDecoration(hintText: 'Message...', isDense: true),
                    onSubmitted: (_) => onSend(),
                  ),
                ),
                IconButton(icon: const Icon(Icons.send, size: 18), color: AppColors.primary, onPressed: onSend),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
