import 'dart:convert';
import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/pack_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/frais/models/frais_model.dart';
import 'package:profexcellent/features/admin/admin_v2/frais/widgets/add_frais_modal.dart';
import 'package:profexcellent/features/admin/admin_v2/frais/widgets/frais_table.dart';
import 'package:profexcellent/features/admin/admin_v2/referentiel/referentiel_list_export.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_export_dialog.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_title.dart';

class FraisScreen extends StatefulWidget {
  const FraisScreen({super.key});

  @override
  State<FraisScreen> createState() => _FraisScreenState();
}

class _FraisScreenState extends State<FraisScreen> {
  final _repo = PackV2Repository();
  final _searchController = TextEditingController();

  List<FraisModel> _items = [];
  List<FraisModel> _trashItems = [];
  bool _loading = true;
  bool _importing = false;
  String? _errorKey;
  FraisType? _typeFilter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorKey = null;
    });
    try {
      final result = await _repo.list(query: const {'categorie': 'frais'});
      final raw = result['data'];
      final list = raw is Map && raw['packs'] is List
          ? (raw['packs'] as List)
              .map((e) =>
                  FraisModel.fromMap(Map<String, dynamic>.from(e as Map)))
              .toList()
          : <FraisModel>[];
      if (!mounted) return;
      setState(() => _items = list);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorKey = 'app.error.server');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadTrash() async {
    final result = await _repo.list(
      query: const {'categorie': 'frais', 'trashed': '1'},
    );
    final raw = result['data'];
    _trashItems = raw is Map && raw['packs'] is List
        ? (raw['packs'] as List)
            .map((e) => FraisModel.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList()
        : <FraisModel>[];
  }

  String _money(double value) {
    final normalized = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2);
    return 'MAD$normalized';
  }

  List<FraisModel> get _visibleItems {
    final query = _searchController.text.trim().toLowerCase();
    return _items.where((item) {
      final matchesQuery =
          query.isEmpty || item.name.toLowerCase().contains(query);
      final matchesType = _typeFilter == null || item.type == _typeFilter;
      return matchesQuery && matchesType;
    }).toList();
  }

  Future<void> _openFormDialog({FraisModel? initialFrais}) async {
    final draft = await showDialog<FraisDraft>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AddFraisModal(initialFrais: initialFrais),
    );
    if (draft == null) return;

    try {
      final payload = _payloadForDraft(draft);
      if (initialFrais == null) {
        await _repo.create(payload);
      } else {
        await _repo.update('${initialFrais.id}', payload);
      }
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            initialFrais == null
                ? 'admin_ui.frais.create_ok'.tr()
                : 'admin_ui.frais.update_ok'.tr(),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('app.error.server'.tr())),
      );
    }
  }

  Map<String, dynamic> _payloadForDraft(FraisDraft draft) {
    return {
      'nom': draft.name,
      'niveau_group': 'primaire',
      'categorie': 'frais',
      'prix': draft.amount,
      'description': '',
      'duree_heures': 0,
      'plan_type': draft.type.backendValue,
      'duration_days': draft.type.durationDays,
      'course_limit': null,
      'description_delta': '',
      'features': const <String>[],
      'is_active': true,
      'is_featured': false,
      'formation_cadre_id': null,
      'formations_ids': const <int>[],
    };
  }

  Future<void> _confirmDelete(FraisModel frais) async {
    final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('app.confirm'.tr()),
            content: Text('admin_ui.frais.delete_confirm'.tr()),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('app.cancel'.tr()),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text('app.delete'.tr()),
              ),
            ],
          ),
        ) ??
        false;
    if (!ok) return;
    try {
      await _repo.delete('${frais.id}');
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('admin_ui.frais.delete_ok'.tr())),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('app.error.server'.tr())),
      );
    }
  }

  Future<void> _openTrashDialog() async {
    try {
      await _loadTrash();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('app.error.server'.tr())),
      );
      return;
    }
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('admin_ui.frais.trash_title'.tr()),
        content: SizedBox(
          width: 520,
          child: _trashItems.isEmpty
              ? Text('admin_ui.frais.trash_empty'.tr())
              : SingleChildScrollView(
                  child: Table(
                    columnWidths: const {
                      0: FlexColumnWidth(),
                      1: FixedColumnWidth(120),
                      2: FixedColumnWidth(88),
                    },
                    children: [
                      for (final item in _trashItems)
                        TableRow(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text(item.name),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text(item.typeLabel),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(4),
                              child: TextButton(
                                onPressed: () async {
                                  try {
                                    await _repo.restorePack('${item.id}');
                                    if (ctx.mounted) Navigator.pop(ctx);
                                    if (!mounted) return;
                                    await _load();
                                  } catch (_) {
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('app.error.server'.tr()),
                                      ),
                                    );
                                  }
                                },
                                child: Text('admin_ui.frais.restore'.tr()),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('admin_ui.form.cancel'.tr()),
          ),
        ],
      ),
    );
  }

  void _openExportDialog() {
    AdminExportDialog.show(
      context,
      titleKey: 'admin_ui.frais.export_title',
      fields: const [
        ExportField(labelKey: 'admin_ui.frais.export_name', key: 'name'),
        ExportField(labelKey: 'admin_ui.frais.export_type', key: 'type'),
        ExportField(labelKey: 'admin_ui.frais.export_amount', key: 'amount'),
      ],
      onExportPdf: (keys) => _runExport(keys, 'pdf'),
      onExportExcel: (keys) => _runExport(keys, 'excel'),
      onExportCsv: (keys) => _runExport(keys, 'csv'),
    );
  }

  Future<void> _runExport(Set<String> keys, String mode) async {
    final rows = _visibleItems;
    if (keys.isEmpty || rows.isEmpty) return;

    final headers = <String>[];
    if (keys.contains('name')) headers.add('admin_ui.frais.export_name'.tr());
    if (keys.contains('type')) headers.add('admin_ui.frais.export_type'.tr());
    if (keys.contains('amount')) {
      headers.add('admin_ui.frais.export_amount'.tr());
    }

    final data = rows.map((item) {
      final line = <String>[];
      if (keys.contains('name')) line.add(item.name);
      if (keys.contains('type')) line.add(item.typeLabel);
      if (keys.contains('amount')) line.add(_money(item.amount));
      return line;
    }).toList();

    try {
      if (mode == 'pdf') {
        await ReferentielListExport.sharePdf(
          title: 'admin_ui.frais.title'.tr(),
          headers: headers,
          rows: data,
          filename: 'frais.pdf',
        );
      } else if (mode == 'csv') {
        await ReferentielListExport.shareCsv(
          headers: headers,
          rows: data,
          filename: 'frais.csv',
        );
      } else {
        await ReferentielListExport.shareExcel(
          headers: headers,
          rows: data,
          filename: 'frais.xlsx',
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('app.error.server'.tr())),
      );
    }
  }

  Future<void> _importFile() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['csv', 'xlsx'],
      withData: true,
    );
    if (picked == null || picked.files.isEmpty) return;
    final file = picked.files.single;
    final bytes = file.bytes;
    if (bytes == null || bytes.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('admin_ui.frais.import_empty'.tr())),
      );
      return;
    }

    setState(() => _importing = true);
    try {
      final drafts = _parseImportFile(file.name, bytes);
      if (drafts.isEmpty) {
        throw const FormatException('No rows');
      }

      for (final draft in drafts) {
        await _repo.create(_payloadForDraft(draft));
      }

      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'admin_ui.frais.import_ok'
                .tr(namedArgs: {'count': '${drafts.length}'}),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('admin_ui.frais.import_error'.tr())),
      );
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  List<FraisDraft> _parseImportFile(String filename, Uint8List bytes) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.csv')) {
      return _parseCsv(bytes);
    }
    return _parseExcel(bytes);
  }

  List<FraisDraft> _parseCsv(Uint8List bytes) {
    final raw = utf8.decode(bytes, allowMalformed: true);
    final lines = const LineSplitter()
        .convert(raw)
        .where((line) => line.trim().isNotEmpty)
        .toList();
    if (lines.length <= 1) return const [];

    final rows = <FraisDraft>[];
    for (final line in lines.skip(1)) {
      final cols = line.split(',').map((e) => e.trim()).toList();
      if (cols.length < 3) continue;
      final draft = _draftFromStrings(cols[0], cols[1], cols[2]);
      if (draft != null) rows.add(draft);
    }
    return rows;
  }

  List<FraisDraft> _parseExcel(Uint8List bytes) {
    final excel = Excel.decodeBytes(bytes);
    if (excel.tables.isEmpty) return const [];
    final sheet = excel.tables.values.first;
    if (sheet.maxRows <= 1) return const [];

    final rows = <FraisDraft>[];
    for (var i = 1; i < sheet.maxRows; i++) {
      final row = sheet.row(i);
      final name =
          row.isNotEmpty ? '${row.elementAtOrNull(0)?.value ?? ''}' : '';
      final type =
          row.length > 1 ? '${row.elementAtOrNull(1)?.value ?? ''}' : '';
      final amount =
          row.length > 2 ? '${row.elementAtOrNull(2)?.value ?? ''}' : '';
      final draft = _draftFromStrings(name, type, amount);
      if (draft != null) rows.add(draft);
    }
    return rows;
  }

  FraisDraft? _draftFromStrings(String name, String type, String amount) {
    final trimmedName = name.trim();
    final parsedAmount = double.tryParse(amount.trim().replaceAll(',', '.'));
    if (trimmedName.isEmpty || parsedAmount == null || parsedAmount <= 0) {
      return null;
    }

    final normalizedType = type.trim().toLowerCase();
    final fraisType = switch (normalizedType) {
      'une fois' || 'once' => FraisType.once,
      'hebdomadaire' || 'weekly' => FraisType.weekly,
      'mensuel' || 'monthly' => FraisType.monthly,
      'trimestriel' || 'quarterly' => FraisType.quarterly,
      'semestriel' ||
      'semester' ||
      'bi-yearly' ||
      'bi_yearly' =>
        FraisType.biYearly,
      'annuel' || 'yearly' => FraisType.yearly,
      _ => FraisType.monthly,
    };

    return FraisDraft(
      name: trimmedName,
      type: fraisType,
      amount: parsedAmount,
    );
  }

  Future<void> _showTypeFilterMenu(BuildContext anchor) async {
    final box = anchor.findRenderObject() as RenderBox?;
    final overlay =
        Navigator.of(context).overlay?.context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null) return;

    final rel = RelativeRect.fromRect(
      Rect.fromPoints(
        box.localToGlobal(Offset.zero),
        box.localToGlobal(Offset(box.size.width, box.size.height)),
      ),
      Offset.zero & overlay.size,
    );

    final selected = await showMenu<FraisType?>(
      context: context,
      position: rel,
      items: [
        PopupMenuItem<FraisType?>(
          value: null,
          child: Text('admin_ui.filters.all'.tr()),
        ),
        for (final type in FraisType.values)
          PopupMenuItem<FraisType?>(
            value: type,
            child: Text(type.label()),
          ),
      ],
    );

    if (selected != null || _typeFilter != null) {
      setState(() => _typeFilter = selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visibleRows = _visibleItems;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageTitle(
          icon: Icons.receipt_long_outlined,
          titleKey: 'admin_ui.frais.title',
          breadcrumbs: const [
            AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            AdminBreadcrumbItem(labelKey: 'admin_ui.frais.title'),
          ],
          actions: [
            FilledButton.icon(
              onPressed: _loading ? null : () => _openFormDialog(),
              icon: const Icon(Icons.add, size: 20),
              label: Text('admin_ui.frais.add'.tr()),
              style: FilledButton.styleFrom(
                backgroundColor: AdminUiColors.primary,
                foregroundColor: const Color(0xFFFFFFFF),
              ),
            ),
            FilledButton.icon(
              onPressed: _loading || _importing ? null : _importFile,
              icon: const Icon(Icons.file_upload_outlined, size: 18),
              label: Text('admin_ui.frais.import'.tr()),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF22C55E),
                foregroundColor: const Color(0xFFFFFFFF),
              ),
            ),
            OutlinedButton.icon(
              onPressed: _loading ? null : _openExportDialog,
              icon: const Icon(Icons.description_outlined, size: 18),
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('admin_ui.frais.export'.tr()),
                  const Icon(Icons.arrow_drop_down, size: 22),
                ],
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AdminUiColors.textPrimary,
                side: const BorderSide(color: AdminUiColors.border),
              ),
            ),
            FilledButton.icon(
              onPressed: _openTrashDialog,
              icon: const Icon(Icons.delete_outline, size: 18),
              label: Text('admin_ui.frais.deleted_records'.tr()),
              style: FilledButton.styleFrom(
                backgroundColor: AdminUiColors.error,
                foregroundColor: const Color(0xFFFFFFFF),
              ),
            ),
          ],
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: _loading
                ? const ProfSkeletonLoader(
                    variant: ProfSkeletonVariant.listItem,
                  )
                : Material(
                    elevation: 0,
                    color: AdminUiColors.bgCard,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: AdminUiColors.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'admin_ui.frais.list_card_title'.tr(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              Builder(
                                builder: (ctx) => OutlinedButton.icon(
                                  onPressed: () => _showTypeFilterMenu(ctx),
                                  icon: const Icon(Icons.filter_list, size: 18),
                                  label: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text('admin_ui.frais.filter'.tr()),
                                      const Icon(Icons.arrow_drop_down,
                                          size: 22),
                                    ],
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AdminUiColors.textPrimary,
                                    side: const BorderSide(
                                      color: AdminUiColors.border,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                          child: TextField(
                            controller: _searchController,
                            decoration: InputDecoration(
                              hintText: 'admin_ui.frais.search_hint'.tr(),
                              isDense: true,
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                size: 20,
                              ),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        Expanded(
                          child: _errorKey != null
                              ? Center(
                                  child: Text(
                                    _errorKey!.tr(),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      color: AdminUiColors.textSecondary,
                                    ),
                                  ),
                                )
                              : visibleRows.isEmpty
                                  ? Center(
                                      child: Text(
                                        'admin_ui.frais.empty'.tr(),
                                        style: const TextStyle(
                                          fontSize: 15,
                                          color: AdminUiColors.textSecondary,
                                        ),
                                      ),
                                    )
                                  : FraisTable(
                                      rows: visibleRows,
                                      money: _money,
                                      onEdit: (item) =>
                                          _openFormDialog(initialFrais: item),
                                      onDelete: _confirmDelete,
                                    ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
