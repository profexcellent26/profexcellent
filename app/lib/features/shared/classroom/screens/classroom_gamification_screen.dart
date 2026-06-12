import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/features/shared/classroom/widgets/classroom_timer_widget.dart';
import 'package:profexcellent/features/shared/classroom/widgets/student_picker_widget.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';

/// Bottom-sheet panel: random student picker + countdown timer + confetti.
class ClassroomGamificationScreen extends StatefulWidget {
  const ClassroomGamificationScreen({super.key, required this.lessonId});

  final String lessonId;

  @override
  State<ClassroomGamificationScreen> createState() =>
      _ClassroomGamificationScreenState();
}

class _ClassroomGamificationScreenState
    extends State<ClassroomGamificationScreen>
    with SingleTickerProviderStateMixin {
  late final ConfettiController _confetti;
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(duration: const Duration(seconds: 3));
    _tab = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final sp = context.read<StudentProvider>();
      if (sp.students.isEmpty) await sp.loadStudents();
    });
  }

  @override
  void dispose() {
    _confetti.dispose();
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<StudentProvider>();
    final scheme = Theme.of(context).colorScheme;

    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle
            const SizedBox(height: AppSpacing.sm),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            // Tab bar
            TabBar(
              controller: _tab,
              tabs: const [
                Tab(icon: Icon(Icons.shuffle), text: 'Tirage au sort'),
                Tab(icon: Icon(Icons.timer_outlined), text: 'Minuteur'),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tab,
                children: [
                  // ── Random picker ─────────────────────────────────────
                  SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Center(
                      child: StudentPickerWidget(
                        students: sp.students,
                        onPicked: (_) {
                          _confetti.play();
                        },
                      ),
                    ),
                  ),
                  // ── Timer ─────────────────────────────────────────────
                  SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Center(
                      child: ClassroomTimerWidget(
                        onFinished: _confetti.play,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        // ── Confetti burst ─────────────────────────────────────────────────
        Align(
          alignment: Alignment.topCenter,
          child: ConfettiWidget(
            confettiController: _confetti,
            blastDirectionality: BlastDirectionality.explosive,
            shouldLoop: false,
            colors: const [
              AppColors.primary,
              AppColors.secondary,
              AppColors.warning,
              AppColors.success,
            ],
            numberOfParticles: 40,
          ),
        ),
      ],
    );
  }
}
