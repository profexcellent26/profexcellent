import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:profexcellent/features/student/controllers/student_messages_controller.dart';
import 'package:profexcellent/features/student/screens/student_chat_screen.dart';
import 'package:profexcellent/features/student/services/student_messages_service.dart';
import 'package:profexcellent/locator.dart';
import 'package:provider/provider.dart';

const Color _kPurple = Color(0xFF534AB7);
const Color _kSelectedBg = Color(0xFFEEEDFE);

/// Teacher DM inbox (`/student/messages`). Tablet: split view; phone: list → chat route.
class StudentMessagesScreen extends StatefulWidget {
  const StudentMessagesScreen({super.key});

  @override
  State<StudentMessagesScreen> createState() => _StudentMessagesScreenState();
}

class _StudentMessagesScreenState extends State<StudentMessagesScreen> {
  int? _selectedId;

  Future<void> _compose() async {
    final svc = locator<StudentMessagesService>();
    List<Map<String, dynamic>> teachers = [];
    try {
      teachers = await svc.getTeachers();
    } catch (_) {}
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(ctx).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Message a teacher',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                ),
                Flexible(
                  child: teachers.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('No teachers available'),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: teachers.length,
                          itemBuilder: (_, i) {
                            final t = teachers[i];
                            final name =
                                '${t['teacher_name'] ?? ''}'.trim();
                            final sub =
                                '${t['teacher_subject'] ?? ''}'.trim();
                            final initials =
                                '${t['teacher_initials'] ?? '?'}'.trim();
                            final tid =
                                int.tryParse('${t['teacher_id'] ?? 0}') ?? 0;
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor:
                                    _kPurple.withValues(alpha: 0.15),
                                foregroundColor: _kPurple,
                                child: Text(
                                  initials.length > 2
                                      ? initials.substring(0, 2)
                                      : initials,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              title: Text(
                                name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: sub.isNotEmpty
                                  ? Text(sub)
                                  : null,
                              onTap: () {
                                Navigator.pop(ctx);
                                _composeFirstMessage(tid, name);
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _composeFirstMessage(int teacherId, String teacherName) async {
    final textCtl = TextEditingController();
    bool? ok;
    var body = '';
    try {
      ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Message $teacherName'),
          content: TextField(
            controller: textCtl,
            autofocus: true,
            minLines: 2,
            maxLines: 5,
            decoration: const InputDecoration(
              hintText: 'First message',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _kPurple),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Send'),
            ),
          ],
        ),
      );
      body = textCtl.text.trim();
    } finally {
      textCtl.dispose();
    }
    if (ok != true || !mounted) return;
    if (body.isEmpty) return;
    final ctrl = context.read<StudentMessagesController>();
    try {
      final data = await ctrl.startConversation(teacherId, body);
      final cid =
          int.tryParse('${data['conversation_id'] ?? ''}'.trim()) ?? 0;
      if (!mounted) return;
      final wide = MediaQuery.sizeOf(context).width > 600;
      await ctrl.loadConversations();
      if (wide && cid > 0) {
        setState(() => _selectedId = cid);
      } else if (cid > 0) {
        context.push('/student/messages/$cid');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text('Could not start conversation')),
        );
      }
    }
  }

  String _fmtTime(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    final t = DateTime.tryParse(iso);
    if (t == null) return '';
    final now = DateTime.now();
    final d = DateTime(t.year, t.month, t.day);
    final dn = DateTime(now.year, now.month, now.day);
    if (d == dn) {
      final two = (int n) => n.toString().padLeft(2, '0');
      return '${two(t.hour)}:${two(t.minute)}';
    }
    return '${t.day}/${t.month}';
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<StudentMessagesController>();
    final wide = MediaQuery.sizeOf(context).width > 600;

    final listPane = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: _buildConversationList(ctrl, wide)),
      ],
    );

    if (!wide) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Messages'),
          actions: [
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: _compose,
            ),
          ],
        ),
        body: listPane,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: _compose,
          ),
        ],
      ),
      body: Row(
        children: [
          Expanded(flex: 5, child: listPane),
          Expanded(
            flex: 7,
            child: _selectedId != null
                ? StudentChatScreen(
                    conversationId: _selectedId!,
                    embedded: true,
                  )
                : Container(
                    color: Colors.grey.shade50,
                    alignment: Alignment.center,
                    child: Text(
                      'Select a conversation',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildConversationList(StudentMessagesController ctrl, bool wide) {
    if (ctrl.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (ctrl.error != null) {
      return Center(child: Text('${ctrl.error}'));
    }
    if (ctrl.conversations.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'No conversations yet',
                style: TextStyle(color: Colors.grey.shade700, fontSize: 16),
              ),
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: _kPurple),
                onPressed: _compose,
                child: const Text('Message a teacher'),
              ),
            ],
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: ctrl.conversations.length,
      itemBuilder: (context, i) {
        final c = ctrl.conversations[i];
        final id = int.tryParse('${c['id'] ?? 0}') ?? 0;
        final name = '${c['teacher_name'] ?? ''}'.trim();
        final sub = '${c['teacher_subject'] ?? ''}'.trim();
        final initials = '${c['teacher_initials'] ?? '?'}'.trim();
        final preview = '${c['last_message'] ?? ''}'.trim();
        final ts = _fmtTime('${c['last_message_at'] ?? ''}'.trim());
        final unread =
            int.tryParse('${c['unread_count'] ?? 0}'.trim()) ?? 0;
        final sel = wide && _selectedId == id;

        return Material(
          color: sel ? _kSelectedBg : Colors.transparent,
          child: InkWell(
            onTap: () {
              if (wide) {
                setState(() => _selectedId = id);
              } else {
                context.push('/student/messages/$id');
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    backgroundColor: _kPurple.withValues(alpha: 0.15),
                    foregroundColor: _kPurple,
                    child: Text(
                      initials.length > 2
                          ? initials.substring(0, 2)
                          : initials,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            Text(
                              ts,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                        if (sub.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  sub,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  preview,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ),
                              if (unread > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: const BoxDecoration(
                                    color: _kPurple,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    unread > 9 ? '9+' : '$unread',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
