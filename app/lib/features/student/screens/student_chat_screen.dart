import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:profexcellent/common/data/app_data.dart';
import 'package:profexcellent/common/utils/constants.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/student/controllers/student_messages_controller.dart';
import 'package:profexcellent/features/student/services/live_chat_service.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

const Color _purple = Color(0xFF534AB7);
const Color _bubbleTeacher = Color(0xFFF0F0F0);

/// Teacher DM thread with REST persistence + live-chat-ws (`conv_{id}`).
class StudentChatScreen extends StatefulWidget {
  const StudentChatScreen({
    super.key,
    required this.conversationId,
    this.embedded = false,
  });

  final int conversationId;
  final bool embedded;

  @override
  State<StudentChatScreen> createState() => _StudentChatScreenState();
}

class _StudentChatScreenState extends State<StudentChatScreen> {
  final LiveChatService _ws = LiveChatService();
  final TextEditingController _text = TextEditingController();
  final ScrollController _scroll = ScrollController();
  StreamSubscription<Map<String, dynamic>>? _wsSub;
  int? _selfUserId;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>().user;
    _selfUserId = int.tryParse(auth?.id ?? '');
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final ctrl = context.read<StudentMessagesController>();
      await ctrl.loadThread(widget.conversationId);
      await _connectWs();
      _scrollToBottom();
    });
  }

  Future<void> _connectWs() async {
    await _ws.disconnect();
    final token = await AppData.getAccessToken();
    if (!mounted || token.isEmpty) return;
    await _ws.connect(
      streamKey: 'conv_${widget.conversationId}',
      accessToken: token,
    );
    _wsSub?.cancel();
    _wsSub = _ws.events.listen(_onWsEvent);
  }

  void _onWsEvent(Map<String, dynamic> evt) {
    final type = '${evt['type'] ?? ''}';
    if (type != 'chat_message') return;
    final uid = int.tryParse('${evt['user_id'] ?? ''}');
    final dbId =
        int.tryParse('${evt['db_id'] ?? evt['id'] ?? ''}'.replaceFirst(RegExp(r'^db_'), ''));
    final text = '${evt['message'] ?? ''}'.trim();
    if (text.isEmpty) return;

    final roleRaw = '${evt['sender_role'] ?? evt['role'] ?? ''}'.toLowerCase();
    final senderRole =
        (roleRaw == 'teacher' || roleRaw == 'prof') ? 'teacher' : 'student';

    final ctrl = context.read<StudentMessagesController>();
    ctrl.appendThreadMessage(<String, dynamic>{
      'id': dbId ?? evt['id'],
      'sender_role': senderRole,
      'content': text,
      'sent_at': DateTime.now().toIso8601String(),
      'is_read': true,
    });

    if (uid != null && _selfUserId != null && uid == _selfUserId) {
      return;
    }
    try {
      SystemSound.play(SystemSoundType.click);
    } catch (_) {}

    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  Future<void> _send() async {
    final raw = _text.text.trim();
    if (raw.isEmpty) return;
    final ctrl = context.read<StudentMessagesController>();
    _text.clear();
    try {
      await ctrl.sendMessage(widget.conversationId, raw);
      _scrollToBottom();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text('Could not send message')),
        );
      }
    }
  }

  Future<void> _pickAndSend() async {
    if (kIsWeb) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Attachments on mobile app only')),
      );
      return;
    }
    final res = await FilePicker.platform.pickFiles();
    if (res == null || res.files.isEmpty) return;
    final f = res.files.first;
    File? file;
    if (f.path != null && f.path!.isNotEmpty) {
      file = File(f.path!);
    }
    if (file == null || !await file.exists()) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text('Could not read file')),
        );
      }
      return;
    }
    final ctrl = context.read<StudentMessagesController>();
    try {
      await ctrl.sendMessage(widget.conversationId, ' ', file: file);
      _scrollToBottom();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text('Could not upload file')),
        );
      }
    }
  }

  String _resolveUploadUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    final base = Uri.parse(Constants.profApiBase);
    final origin =
        '${base.scheme}://${base.host}${base.hasPort ? ':${base.port}' : ''}';
    return '$origin${path.startsWith('/') ? '' : '/'}$path';
  }

  @override
  void dispose() {
    _wsSub?.cancel();
    unawaited(_ws.disconnect());
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<StudentMessagesController>();
    final meta = ctrl.activeConversationMeta;
    final title = '${meta?['teacher_name'] ?? ''}'.trim();
    final subject = '${meta?['teacher_subject'] ?? ''}'.trim();
    final initials =
        _twoChars('${meta?['teacher_initials'] ?? '?'}'.trim());

    if (widget.embedded) {
      return Material(
        color: Colors.white,
        child: Column(
          children: [
            _chatAppBarRow(context, initials, title, subject),
            Expanded(child: _buildMessageList(ctrl)),
            _buildInputBar(),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 8,
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: _purple.withValues(alpha: 0.15),
              foregroundColor: _purple,
              child: Text(
                initials,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title.isEmpty ? 'Chat' : title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subject.isNotEmpty)
                    Text(
                      subject,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(child: _buildMessageList(ctrl)),
          _buildInputBar(),
        ],
      ),
    );
  }

  String _twoChars(String s) {
    if (s.length <= 2) return s.isEmpty ? '?' : s;
    return s.substring(0, 2);
  }

  Widget _chatAppBarRow(
    BuildContext context,
    String initials,
    String title,
    String subject,
  ) {
    return Material(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: _purple.withValues(alpha: 0.15),
              foregroundColor: _purple,
              child: Text(
                initials,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title.isEmpty ? 'Chat' : title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subject.isNotEmpty)
                    Text(
                      subject,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageList(StudentMessagesController ctrl) {
    if (ctrl.isThreadLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final asc = ctrl.threadMessages;
    if (asc.isEmpty) {
      return const Center(child: Text('No messages yet'));
    }
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      itemCount: asc.length,
      itemBuilder: (context, i) {
        final m = asc[i];
        final showTs = i > 0 &&
            _gapGt5Min(asc[i]['sent_at'], asc[i - 1]['sent_at']);

        final isStudent = '${m['sender_role']}' == 'student';
        final content = '${m['content'] ?? ''}'.trim();
        final attach = '${m['attachment_url'] ?? ''}'.trim();
        final bubble = Align(
          alignment:
              isStudent ? Alignment.centerRight : Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.78,
            ),
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isStudent ? _purple : _bubbleTeacher,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (content.isNotEmpty && content != ' ')
                    SelectableText(
                      content,
                      style: TextStyle(
                        color: isStudent ? Colors.white : Colors.black87,
                      ),
                    ),
                  if (attach.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: InkWell(
                        onTap: () async {
                          final url = _resolveUploadUrl(attach);
                          final u = Uri.tryParse(url);
                          if (u != null && await canLaunchUrl(u)) {
                            await launchUrl(u,
                                mode: LaunchMode.externalApplication);
                          }
                        },
                        child: Text(
                          'Attachment',
                          style: TextStyle(
                            color: isStudent ? Colors.white : _purple,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );

        if (!showTs) return bubble;

        final t = _parseTime(m['sent_at']);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Center(
                child: Text(
                  t != null ? _fmtTime(t) : '',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                ),
              ),
            ),
            bubble,
          ],
        );
      },
    );
  }

  /// True if chronological gap from previous message to [cur] exceeds 5 minutes.
  bool _gapGt5Min(dynamic cur, dynamic prev) {
    final tC = _parseTime(cur);
    final tP = _parseTime(prev);
    if (tC == null || tP == null) return false;
    return tC.difference(tP).inMinutes.abs() > 5;
  }

  DateTime? _parseTime(dynamic v) {
    if (v == null) return null;
    return DateTime.tryParse(v.toString());
  }

  String _fmtTime(DateTime t) {
    final two = (int n) => n.toString().padLeft(2, '0');
    return '${two(t.hour)}:${two(t.minute)}';
  }

  Widget _buildInputBar() {
    return Material(
      elevation: 6,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              IconButton(
                onPressed: _pickAndSend,
                icon: const Icon(Icons.attach_file_outlined),
                color: _purple,
              ),
              Expanded(
                child: TextField(
                  controller: _text,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.newline,
                  decoration: const InputDecoration(
                    hintText: 'Message',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _text,
                builder: (_, v, __) {
                  final ok = v.text.trim().isNotEmpty;
                  return FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: _purple,
                      disabledBackgroundColor: Colors.grey.shade300,
                    ),
                    onPressed: ok ? _send : null,
                    child: const Icon(Icons.send, size: 20),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
