import 'dart:convert';
import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/locator.dart';

/// Import CSV des matières (client → POST /v2/matieres par ligne).
class MatieresImportScreen extends StatefulWidget {
  const MatieresImportScreen({super.key});

  static const path = '/admin/matieres/import';

  @override
  State<MatieresImportScreen> createState() => _MatieresImportScreenState();
}

class _MatieresImportScreenState extends State<MatieresImportScreen> {
  final _api = locator<ProfSchoolApiClient>();
  bool _busy = false;
  String? _pickedName;
  Uint8List? _pickedBytes;

  bool _ok(dynamic data) => data is Map && data['success'] == true;

  static const _template = 'nom,categorie,niveau_group\n'
      'Exemple,sciences,college\n';

  Future<void> _downloadTemplate() async {
    final bytes = Uint8List.fromList(utf8.encode(_template));
    final xf = XFile.fromData(
      bytes,
      mimeType: 'text/csv',
      name: 'modele_matieres.csv',
    );
    await Share.shareXFiles([xf]);
  }

  Future<void> _pickFile() async {
    final r = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['csv', 'txt'],
      withData: true,
    );
    if (r == null || r.files.isEmpty) return;
    final f = r.files.first;
    final bytes = f.bytes;
    if (bytes == null) return;
    setState(() {
      _pickedName = f.name;
      _pickedBytes = bytes;
    });
  }

  Future<void> _runImport() async {
    final bytes = _pickedBytes;
    if (bytes == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('matieres.import.no_file'.tr())),
        );
      }
      return;
    }
    setState(() => _busy = true);
    try {
      final text = utf8.decode(bytes);
      final lines = text
          .split(RegExp(r'\r?\n'))
          .where((l) => l.trim().isNotEmpty)
          .toList();
      if (lines.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('matieres.import.empty'.tr())),
          );
        }
        return;
      }
      var start = 0;
      final h = lines[0].toLowerCase();
      if (h.contains('nom') && h.contains('categorie')) {
        start = 1;
      }
      var okCount = 0;
      var errCount = 0;
      for (var i = start; i < lines.length; i++) {
        final parts = lines[i].split(',');
        if (parts.isEmpty) continue;
        final nom = parts[0].trim();
        if (nom.isEmpty) continue;
        final cat =
            parts.length > 1 ? parts[1].trim().toLowerCase() : 'litteraire';
        final ng =
            parts.length > 2 ? parts[2].trim().toLowerCase() : 'primaire';
        final body = <String, dynamic>{
          'nom': nom,
          'categorie': cat,
          'niveau_group': ng,
        };
        try {
          final res = await _api.post('/v2/matieres', data: body);
          if (_ok(res.data)) {
            okCount++;
          } else {
            errCount++;
          }
        } catch (_) {
          errCount++;
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'matieres.import.result'.tr(
                namedArgs: {'ok': '$okCount', 'err': '$errCount'},
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AdminUiLayout.pageGutter,
            16,
            AdminUiLayout.pageGutter,
            8,
          ),
          child: Text(
            'matieres.import.title'.tr(),
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AdminUiColors.textPrimary,
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AdminUiLayout.pageGutter,
            ),
            child: Material(
              elevation: 0,
              color: AdminUiColors.bgCard,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AdminUiColors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AdminUiColors.primaryLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'matieres.import.instructions'.tr(),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: AdminUiColors.primary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text('• ${'matieres.import.rule1'.tr()}'),
                          Text('• ${'matieres.import.rule2'.tr()}'),
                          Text('• ${'matieres.import.rule3'.tr()}'),
                          Text('• ${'matieres.import.rule4'.tr()}'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _downloadTemplate,
                      icon: const Icon(Icons.download_outlined),
                      label: Text('matieres.import.download_template'.tr()),
                      style: FilledButton.styleFrom(
                        backgroundColor: AdminUiColors.primary,
                        foregroundColor: const Color(0xFFFFFFFF),
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 16,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'matieres.import.select_file'.tr(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: _busy ? null : _pickFile,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        alignment: Alignment.centerLeft,
                      ),
                      child: Row(
                        children: [
                          Text(
                            'matieres.import.choose_file'.tr(),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _pickedName ??
                                  'matieres.import.no_file_chosen'.tr(),
                              style: TextStyle(
                                color: _pickedName == null
                                    ? AdminUiColors.textSecondary
                                    : AdminUiColors.textPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: _busy ? null : _runImport,
                      icon: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFFFFFFFF),
                              ),
                            )
                          : const Icon(Icons.upload_file_outlined),
                      label: Text('matieres.import.submit'.tr()),
                      style: FilledButton.styleFrom(
                        backgroundColor: AdminUiColors.primary,
                        foregroundColor: const Color(0xFFFFFFFF),
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
