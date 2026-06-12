import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/features/shared/classroom/providers/classroom_provider.dart';

/// Floating toolbar for pen, eraser, color picker and undo.
class DrawingToolbar extends StatelessWidget {
  const DrawingToolbar({super.key});

  static const _colors = [
    Color(0xFFEF4444),
    Color(0xFFF59E0B),
    Color(0xFF10B981),
    Color(0xFF4F46E5),
    Color(0xFF0F172A),
    Color(0xFFFFFFFF),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ClassroomProvider>();
    final scheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(AppRadius.large),
        boxShadow: const [BoxShadow(blurRadius: 12, color: Colors.black12)],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ToolBtn(
            icon: Icons.edit_outlined,
            active: p.drawTool == DrawTool.pen,
            onTap: () => p.setDrawTool(
                p.drawTool == DrawTool.pen ? DrawTool.none : DrawTool.pen),
          ),
          _ToolBtn(
            icon: Icons.remove_circle_outline,
            active: p.drawTool == DrawTool.eraser,
            onTap: () => p.setDrawTool(
                p.drawTool == DrawTool.eraser
                    ? DrawTool.none
                    : DrawTool.eraser),
          ),
          const SizedBox(width: AppSpacing.xs),
          // Color swatches
          ..._colors.map((c) => _ColorDot(
                color: c,
                selected: p.penColor == c,
                onTap: () {
                  p.setPenColor(c);
                  if (p.drawTool != DrawTool.pen) p.setDrawTool(DrawTool.pen);
                },
              )),
          const SizedBox(width: AppSpacing.xs),
          // Stroke width
          _ToolBtn(
            icon: Icons.line_weight,
            active: false,
            onTap: () => _showWidthPicker(context, p),
          ),
          _ToolBtn(
            icon: Icons.undo,
            active: false,
            onTap: p.undoLastStroke,
          ),
          _ToolBtn(
            icon: Icons.delete_outline,
            active: false,
            onTap: () => _confirmClear(context, p),
          ),
          _ToolBtn(
            icon: Icons.save_outlined,
            active: false,
            onTap: p.saveCurrentAnnotations,
          ),
        ],
      ),
    );
  }

  void _showWidthPicker(BuildContext context, ClassroomProvider p) {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => _WidthPickerSheet(provider: p),
    );
  }

  void _confirmClear(BuildContext context, ClassroomProvider p) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Effacer la page ?'),
        content: const Text(
            'Toutes les annotations de cette page seront supprimées.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Annuler')),
          FilledButton(
            onPressed: () {
              p.clearPage();
              Navigator.of(ctx).pop();
            },
            child: const Text('Effacer'),
          ),
        ],
      ),
    );
  }
}

class _ToolBtn extends StatelessWidget {
  const _ToolBtn({
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      icon: Icon(icon),
      color: active ? AppColors.primary : scheme.onSurface,
      iconSize: 22,
      onPressed: onTap,
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 22,
        height: 22,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: selected
              ? Border.all(color: AppColors.primary, width: 2.5)
              : Border.all(color: Colors.black26, width: 1),
        ),
      ),
    );
  }
}

class _WidthPickerSheet extends StatelessWidget {
  const _WidthPickerSheet({required this.provider});
  final ClassroomProvider provider;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Épaisseur du trait',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: AppSpacing.md),
          Slider(
            min: 1,
            max: 20,
            value: provider.penWidth,
            label: provider.penWidth.toStringAsFixed(1),
            onChanged: provider.setPenWidth,
          ),
        ],
      ),
    );
  }
}
