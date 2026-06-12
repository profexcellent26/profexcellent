import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';

/// Rich text editor (flutter_quill) styled for centre admin forms.
class AdminRichTextField extends StatelessWidget {
  const AdminRichTextField({
    super.key,
    required this.controller,
    this.minHeight = 220,
    this.label,
  });

  final QuillController controller;
  final double minHeight;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              label!,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        QuillSimpleToolbar(
          controller: controller,
          config: const QuillSimpleToolbarConfig(
            showFontFamily: false,
            showFontSize: false,
            showSearchButton: false,
            showSubscript: false,
            showSuperscript: false,
            showInlineCode: false,
            showAlignmentButtons: true,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: minHeight,
          decoration: BoxDecoration(
            color: const Color(0xFFFFFFFF),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AdminUiColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: QuillEditor.basic(
            controller: controller,
            config: const QuillEditorConfig(
              padding: EdgeInsets.all(12),
            ),
          ),
        ),
      ],
    );
  }
}
