import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';

/// Live course control panel — start/stop sessions, manage participants.
class TeacherLiveScreen extends StatefulWidget {
  const TeacherLiveScreen({super.key});

  @override
  State<TeacherLiveScreen> createState() => _TeacherLiveScreenState();
}

class _TeacherLiveScreenState extends State<TeacherLiveScreen> {
  bool _isLive = false;
  int _secondsElapsed = 0;
  Timer? _timer;
  String? _selectedClassId;
  String _topic = '';
  final _topicCtrl = TextEditingController();
  int _participantCount = 0;
  final List<_ChatMsg> _chat = [];
  final _chatCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final sp = context.read<StudentProvider>();
      if (sp.classes.isEmpty) await sp.loadClasses();
      if (sp.students.isEmpty) await sp.loadStudents();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _topicCtrl.dispose();
    _chatCtrl.dispose();
    super.dispose();
  }

  void _startSession() {
    if (_topic.isEmpty || _selectedClassId == null) return;
    setState(() {
      _isLive = true;
      _secondsElapsed = 0;
      _participantCount =
          context.read<StudentProvider>().students
              .where((s) => s.classId == _selectedClassId)
              .length;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _secondsElapsed++);
    });
  }

  void _stopSession() {
    _timer?.cancel();
    setState(() {
      _isLive = false;
      _secondsElapsed = 0;
      _chat.clear();
    });
  }

  String get _elapsed {
    final h = _secondsElapsed ~/ 3600;
    final m = (_secondsElapsed % 3600) ~/ 60;
    final s = _secondsElapsed % 60;
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<StudentProvider>();
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cours en direct'),
        actions: [
          if (_isLive)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: Chip(
                label: Text(
                  '● LIVE  $_elapsed',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700),
                ),
                backgroundColor: AppColors.error,
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // ── Session setup card ────────────────────────────────────────────
          if (!_isLive) ...[
            _SectionLabel('Configurer la session'),
            const SizedBox(height: AppSpacing.sm),
            ProfCard(
              variant: ProfCardVariant.elevated,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    value: _selectedClassId,
                    decoration: const InputDecoration(
                      labelText: 'Sélectionner une classe',
                      prefixIcon:
                          Icon(Icons.class_outlined),
                      border: OutlineInputBorder(),
                    ),
                    items: sp.classes
                        .map((c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(c.name),
                            ))
                        .toList(),
                    onChanged: (v) =>
                        setState(() => _selectedClassId = v),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _topicCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Sujet du cours',
                      hintText: 'ex: Chapitre 3 — Les fractions',
                      prefixIcon:
                          Icon(Icons.subject_outlined),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (v) => setState(() => _topic = v),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ProfButton(
                    label: 'Démarrer le cours en direct',
                    leading: const Icon(Icons.videocam_outlined,
                        color: Colors.white, size: 18),
                    onPressed:
                        _selectedClassId != null && _topic.isNotEmpty
                            ? _startSession
                            : null,
                    fullWidth: true,
                  ),
                ],
              ),
            ),
          ],

          // ── Live session panel ───────────────────────────────────────────
          if (_isLive) ...[
            // Stats row
            Row(
              children: [
                _LiveStat(
                    label: 'Durée',
                    value: _elapsed,
                    icon: Icons.timer_outlined,
                    color: AppColors.primary),
                const SizedBox(width: AppSpacing.sm),
                _LiveStat(
                    label: 'Participants',
                    value: '$_participantCount',
                    icon: Icons.people_outline,
                    color: AppColors.success),
                const SizedBox(width: AppSpacing.sm),
                _LiveStat(
                    label: 'Messages',
                    value: '${_chat.length}',
                    icon: Icons.chat_bubble_outline,
                    color: AppColors.secondary),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // Topic banner
            ProfCard(
              variant: ProfCardVariant.gradient,
              child: Row(
                children: [
                  const Icon(Icons.cast,
                      color: Colors.white, size: 28),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Cours en cours',
                            style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12)),
                        Text(
                          _topic,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 16),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Teacher actions
            _SectionLabel('Actions enseignant'),
            const SizedBox(height: AppSpacing.sm),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: AppSpacing.sm,
              crossAxisSpacing: AppSpacing.sm,
              childAspectRatio: 1.1,
              children: [
                _ActionBtn(
                    icon: Icons.front_hand_outlined,
                    label: 'Questions',
                    color: AppColors.warning,
                    onTap: () {}),
                _ActionBtn(
                    icon: Icons.poll_outlined,
                    label: 'Sondage',
                    color: AppColors.primary,
                    onTap: () {}),
                _ActionBtn(
                    icon: Icons.quiz_outlined,
                    label: 'Quiz',
                    color: AppColors.success,
                    onTap: () {}),
                _ActionBtn(
                    icon: Icons.screen_share_outlined,
                    label: 'Partage',
                    color: AppColors.secondary,
                    onTap: () {}),
                _ActionBtn(
                    icon: Icons.casino_outlined,
                    label: 'Tirage',
                    color: AppColors.error,
                    onTap: () {
                      final students = context
                          .read<StudentProvider>()
                          .students
                          .where((s) => s.classId == _selectedClassId)
                          .toList();
                      if (students.isEmpty) return;
                      students.shuffle();
                      showDialog<void>(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: const Text('Élève sélectionné 🎲'),
                          content: Text(
                            students.first.fullName,
                            style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary),
                          ),
                          actions: [
                            TextButton(
                                onPressed: () =>
                                    Navigator.of(context).pop(),
                                child: const Text('OK'))
                          ],
                        ),
                      );
                    }),
                _ActionBtn(
                    icon: Icons.record_voice_over_outlined,
                    label: 'Muet tout',
                    color: AppColors.secondary,
                    onTap: () {}),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // Live chat
            _SectionLabel('Chat en direct'),
            const SizedBox(height: AppSpacing.sm),
            ProfCard(
              variant: ProfCardVariant.bordered,
              child: Column(
                children: [
                  SizedBox(
                    height: 180,
                    child: _chat.isEmpty
                        ? Center(
                            child: Text(
                              'Aucun message pour l\'instant.',
                              style: TextStyle(
                                  color: scheme.onSurface
                                      .withValues(alpha: 0.4)),
                            ),
                          )
                        : ListView.builder(
                            itemCount: _chat.length,
                            itemBuilder: (_, i) => Padding(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 3),
                              child: Row(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${_chat[i].sender}: ',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                        color: AppColors.primary),
                                  ),
                                  Expanded(
                                    child: Text(
                                      _chat[i].text,
                                      style: const TextStyle(
                                          fontSize: 12),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ),
                  const Divider(height: 1),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _chatCtrl,
                          decoration: const InputDecoration(
                            hintText: 'Message aux élèves...',
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: AppSpacing.xs),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.send,
                            color: AppColors.primary),
                        onPressed: () {
                          final msg = _chatCtrl.text.trim();
                          if (msg.isEmpty) return;
                          setState(() {
                            _chat.add(
                                _ChatMsg(sender: 'Vous', text: msg));
                            _chatCtrl.clear();
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Stop button
            FilledButton.icon(
              onPressed: _stopSession,
              icon: const Icon(Icons.stop_circle_outlined),
              label: const Text('Terminer le cours'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.error,
                minimumSize: const Size.fromHeight(52),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

class _ChatMsg {
  const _ChatMsg({required this.sender, required this.text});
  final String sender;
  final String text;
}

class _LiveStat extends StatelessWidget {
  const _LiveStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: ProfCard(
        variant: ProfCardVariant.bordered,
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 4),
            Text(value,
                style: TextStyle(
                    color: color,
                    fontSize: 18,
                    fontWeight: FontWeight.w800)),
            Text(label,
                style: TextStyle(
                    fontSize: 10,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.6))),
          ],
        ),
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  const _ActionBtn({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.medium),
      child: Container(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppRadius.medium),
          border: Border.all(
              color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: AppTextStyles.forLocale(
          context,
          color: Theme.of(context).colorScheme.onSurface,
          size: 15,
          weight: FontWeight.w700,
        ));
  }
}
