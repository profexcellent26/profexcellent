import 'dart:async';
import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';

/// Standalone countdown/stopwatch widget for in-class activities.
class ClassroomTimerWidget extends StatefulWidget {
  const ClassroomTimerWidget({super.key, this.onFinished});

  final VoidCallback? onFinished;

  @override
  State<ClassroomTimerWidget> createState() => _ClassroomTimerWidgetState();
}

class _ClassroomTimerWidgetState extends State<ClassroomTimerWidget> {
  int _totalSeconds = 300; // 5 min default
  int _elapsed = 0;
  bool _running = false;
  Timer? _ticker;

  int get _remaining => (_totalSeconds - _elapsed).clamp(0, _totalSeconds);
  double get _progress =>
      _totalSeconds > 0 ? _elapsed / _totalSeconds : 0;

  String _format(int secs) {
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _start() {
    if (_running || _remaining == 0) return;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {
        _elapsed++;
        if (_elapsed >= _totalSeconds) {
          _running = false;
          _ticker?.cancel();
          widget.onFinished?.call();
        }
      });
    });
    setState(() => _running = true);
  }

  void _pause() {
    _ticker?.cancel();
    setState(() => _running = false);
  }

  void _reset() {
    _ticker?.cancel();
    setState(() {
      _running = false;
      _elapsed = 0;
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isUrgent = _remaining <= 30 && _remaining > 0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 140,
          height: 140,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: 1 - _progress,
                  strokeWidth: 8,
                  backgroundColor: scheme.surfaceContainerHighest,
                  color: isUrgent ? AppColors.error : AppColors.primary,
                ),
              ),
              Text(
                _format(_remaining),
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: isUrgent ? AppColors.error : scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        // Preset buttons
        Wrap(
          spacing: AppSpacing.xs,
          children: [30, 60, 120, 300, 600].map((secs) {
            return OutlinedButton(
              onPressed: () {
                _reset();
                setState(() => _totalSeconds = secs);
              },
              child: Text(
                secs < 60
                    ? '${secs}s'
                    : secs < 3600
                        ? '${secs ~/ 60}m'
                        : '${secs ~/ 3600}h',
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton.filled(
              onPressed: _running ? _pause : _start,
              icon: Icon(_running ? Icons.pause : Icons.play_arrow),
            ),
            const SizedBox(width: AppSpacing.sm),
            IconButton.outlined(
              onPressed: _reset,
              icon: const Icon(Icons.replay),
            ),
          ],
        ),
      ],
    );
  }
}
