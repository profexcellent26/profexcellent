import 'dart:math';
import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/features/shared/students/data/models/student_model.dart';

/// Animated random student picker — shows a spin-drum animation then reveals
/// a random student from the provided list.
class StudentPickerWidget extends StatefulWidget {
  const StudentPickerWidget({
    super.key,
    required this.students,
    this.onPicked,
  });

  final List<StudentModel> students;
  final ValueChanged<StudentModel>? onPicked;

  @override
  State<StudentPickerWidget> createState() => _StudentPickerWidgetState();
}

class _StudentPickerWidgetState extends State<StudentPickerWidget>
    with TickerProviderStateMixin {
  late final AnimationController _spinCtrl;
  late final Animation<double> _spin;
  StudentModel? _picked;
  bool _spinning = false;

  @override
  void initState() {
    super.initState();
    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _spin = CurvedAnimation(parent: _spinCtrl, curve: Curves.easeOutBack);
    _spinCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() => _spinning = false);
      }
    });
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
    super.dispose();
  }

  void _pick() {
    if (widget.students.isEmpty || _spinning) return;
    final rng = Random();
    final picked = widget.students[rng.nextInt(widget.students.length)];
    setState(() {
      _picked = picked;
      _spinning = true;
    });
    _spinCtrl
      ..reset()
      ..forward();
    widget.onPicked?.call(picked);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _spin,
          builder: (_, __) {
            return Transform.scale(
              scale: _spinning ? (0.85 + 0.15 * _spin.value) : 1.0,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [AppColors.primary, AppColors.secondary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: const [
                    BoxShadow(blurRadius: 16, color: Colors.black26),
                  ],
                ),
                alignment: Alignment.center,
                child: _picked == null
                    ? const Icon(Icons.person, size: 52, color: Colors.white)
                    : Text(
                        _picked!.firstName.isNotEmpty
                            ? _picked!.firstName[0].toUpperCase() +
                                (_picked!.lastName.isNotEmpty
                                    ? _picked!.lastName[0].toUpperCase()
                                    : '')
                            : '?',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        if (_picked != null && !_spinning)
          AnimatedOpacity(
            opacity: 1.0,
            duration: AppDurations.normal,
            child: Text(
              _picked!.fullName,
              style: AppTextStyles.forLocale(
                context,
                color: scheme.onSurface,
                size: 17,
                weight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        FilledButton.icon(
          onPressed: widget.students.isEmpty ? null : _pick,
          icon: const Icon(Icons.shuffle),
          label: const Text('Choisir un élève'),
        ),
      ],
    );
  }
}
