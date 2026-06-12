import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';

/// Champ proposé dans le dialogue d’export (style EduSchoolConnect).
class ExportField {
  const ExportField({
    required this.labelKey,
    required this.key,
  });

  final String labelKey;
  final String key;
}

/// Dialogue modal : cases à cocher + Annuler / PDF / Excel / CSV.
class AdminExportDialog extends StatefulWidget {
  const AdminExportDialog({
    super.key,
    required this.titleKey,
    required this.fields,
    required this.onExportPdf,
    required this.onExportExcel,
    required this.onExportCsv,
  });

  final String titleKey;
  final List<ExportField> fields;
  final void Function(Set<String> selectedKeys) onExportPdf;
  final void Function(Set<String> selectedKeys) onExportExcel;
  final void Function(Set<String> selectedKeys) onExportCsv;

  static Future<void> show(
    BuildContext context, {
    required String titleKey,
    required List<ExportField> fields,
    required void Function(Set<String> selectedKeys) onExportPdf,
    required void Function(Set<String> selectedKeys) onExportExcel,
    required void Function(Set<String> selectedKeys) onExportCsv,
  }) {
    return showDialog<void>(
      context: context,
      barrierColor: const Color(0x8A000000),
      builder: (ctx) => AdminExportDialog(
        titleKey: titleKey,
        fields: fields,
        onExportPdf: onExportPdf,
        onExportExcel: onExportExcel,
        onExportCsv: onExportCsv,
      ),
    );
  }

  @override
  State<AdminExportDialog> createState() => _AdminExportDialogState();
}

class _AdminExportDialogState extends State<AdminExportDialog> {
  late List<bool> _checked;

  @override
  void initState() {
    super.initState();
    _checked = List<bool>.filled(widget.fields.length, true);
  }

  Set<String> _selectedKeys() {
    final keys = <String>{};
    for (var i = 0; i < widget.fields.length; i++) {
      if (_checked[i]) keys.add(widget.fields[i].key);
    }
    return keys;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      widget.titleKey.tr(),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AdminUiColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 22),
                    style: IconButton.styleFrom(
                      foregroundColor: AdminUiColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < widget.fields.length; i++)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _checked[i],
                  onChanged: (v) => setState(() => _checked[i] = v ?? false),
                  title: Text(
                    widget.fields[i].labelKey.tr(),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AdminUiColors.escTeal,
                      side: const BorderSide(
                          color: AdminUiColors.escTeal, width: 1.5),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    child: Text('export_dialog.cancel'.tr()),
                  ),
                  FilledButton.icon(
                    onPressed: () {
                      final s = _selectedKeys();
                      Navigator.pop(context);
                      widget.onExportPdf(s);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AdminUiColors.primary,
                      foregroundColor: const Color(0xFFFFFFFF),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                    label: Text('export_dialog.pdf'.tr()),
                  ),
                  FilledButton.icon(
                    onPressed: () {
                      final s = _selectedKeys();
                      Navigator.pop(context);
                      widget.onExportExcel(s);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AdminUiColors.success,
                      foregroundColor: const Color(0xFFFFFFFF),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    icon: const Icon(Icons.table_chart_outlined, size: 18),
                    label: Text('export_dialog.excel'.tr()),
                  ),
                  FilledButton.icon(
                    onPressed: () {
                      final s = _selectedKeys();
                      Navigator.pop(context);
                      widget.onExportCsv(s);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AdminUiColors.escAmber,
                      foregroundColor: const Color(0xFFFFFFFF),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    icon: const Icon(Icons.description_outlined, size: 18),
                    label: Text('export_dialog.csv'.tr()),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
