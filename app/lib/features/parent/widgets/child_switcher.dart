import 'package:flutter/material.dart';
import 'package:profexcellent/features/parent/models/child_model.dart';

const Color _kPurple = Color(0xFF534AB7);

/// Dropdown to pick the active child when [children.length] > 1.
class ChildSwitcher extends StatelessWidget {
  const ChildSwitcher({
    super.key,
    required this.children,
    required this.selectedId,
    required this.onChanged,
  });

  final List<ChildSummary> children;
  final int? selectedId;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    if (children.length <= 1) {
      return const SizedBox.shrink();
    }
    final sid = selectedId ?? children.first.id;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFEBEBEB)),
        borderRadius: BorderRadius.circular(10),
        color: Colors.white,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: sid,
          icon: const Icon(Icons.expand_more_rounded, color: _kPurple),
          items: children
              .map(
                (c) => DropdownMenuItem<int>(
                  value: c.id,
                  child: Text(
                    c.name.isEmpty ? 'Child ${c.id}' : c.name,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}
