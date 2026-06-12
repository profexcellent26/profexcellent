import 'dart:convert';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/providers/theme_provider.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/centre_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/enseignants_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/etudiants_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/centre_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/rappel_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_data_table.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';

class ParametresScreen extends StatefulWidget {
  const ParametresScreen({
    super.key,
    this.appOnly = false,
    this.focusLanguages = false,
  });
  final bool appOnly;
  final bool focusLanguages;

  @override
  State<ParametresScreen> createState() => _ParametresScreenState();
}

class _ParametresScreenState extends State<ParametresScreen>
    with SingleTickerProviderStateMixin {
  final _repo = CentreV2Repository();
  final _etuRepo = EtudiantsV2Repository();
  final _ensRepo = EnseignantsV2Repository();
  final _nom = TextEditingController();
  final _slogan = TextEditingController();
  final _adresse = TextEditingController();
  final _tel = TextEditingController();
  final _email = TextEditingController();
  final _site = TextEditingController();
  final _fraisIns = TextEditingController(text: '0');
  final _mensuel = TextEditingController(text: '0');
  final _jourLimit = TextEditingController(text: '5');
  final _annee = TextEditingController();
  final _userSearch = TextEditingController();
  final _applicationScroll = ScrollController();
  final _languagesSectionKey = GlobalKey();
  bool _rappels = true;
  String _langue = 'fr';
  bool _saving = false;
  int? _themeColorIndex;
  TabController? _tab;
  List<Map<String, dynamic>> _users = [];
  String _userQuery = '';
  List<_SupportedLanguage> _supportedLanguages = const [];

  static const _palette = [
    Color(0xFF4F46E5),
    Color(0xFF059669),
    Color(0xFFDC2626),
    Color(0xFFEA580C),
    Color(0xFF7C3AED),
    Color(0xFF0891B2),
    Color(0xFFCA8A04),
    Color(0xFF52525B),
  ];

  @override
  void initState() {
    super.initState();
    if (!widget.appOnly) {
      _tab = TabController(length: 5, vsync: this);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final prov = context.read<CentreV2Provider>();
      await prov.load();
      if (!mounted) return;
      _nom.text = '${prov.centre['nom'] ?? ''}';
      _slogan.text = '${prov.centre['slogan'] ?? ''}';
      _adresse.text = '${prov.centre['adresse'] ?? ''}';
      _tel.text = '${prov.centre['tel'] ?? prov.centre['telephone'] ?? ''}';
      _email.text = '${prov.centre['email'] ?? ''}';
      _site.text = '${prov.centre['site_web'] ?? ''}';
      _fraisIns.text = '${prov.parametres['frais_inscription_defaut'] ?? 0}';
      _mensuel.text = '${prov.parametres['montant_mensuel_defaut'] ?? 0}';
      _jourLimit.text = '${prov.parametres['jour_limite_paiement'] ?? 5}';
      _annee.text = '${prov.parametres['annee_scolaire_courante'] ?? ''}';
      _rappels = (prov.parametres['envoi_rappels_auto'] ?? 1) == 1;
      _langue = '${prov.parametres['langue_defaut'] ?? 'fr'}';
      _supportedLanguages = _parseSupportedLanguages(prov.parametres);
      _langue = _ensureSelectedLanguage(_langue);
      setState(() {});
      if (widget.focusLanguages) {
        _scrollToLanguagesSection();
      }
      await _loadUsers();
      if (mounted) {
        context.read<RappelV2Provider>().loadHistorique();
      }
    });
  }

  Future<void> _loadUsers() async {
    try {
      final e = await _etuRepo.list(query: {'per_page': 100, 'page': 1});
      final en = await _ensRepo.list(query: {'per_page': 100, 'page': 1});
      final el = e['data'] is List
          ? (e['data'] as List)
              .map((x) => {
                    ...Map<String, dynamic>.from(x as Map),
                    '_role': 'etudiant',
                  })
              .toList()
          : <Map<String, dynamic>>[];
      final enl = en['data'] is List
          ? (en['data'] as List)
              .map((x) => {
                    ...Map<String, dynamic>.from(x as Map),
                    '_role': 'enseignant',
                  })
              .toList()
          : <Map<String, dynamic>>[];
      _users = [...el, ...enl];
      if (mounted) setState(() {});
    } catch (_) {}
  }

  @override
  void dispose() {
    _tab?.dispose();
    _nom.dispose();
    _slogan.dispose();
    _adresse.dispose();
    _tel.dispose();
    _email.dispose();
    _site.dispose();
    _fraisIns.dispose();
    _mensuel.dispose();
    _jourLimit.dispose();
    _annee.dispose();
    _userSearch.dispose();
    _applicationScroll.dispose();
    super.dispose();
  }

  void _scrollToLanguagesSection() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final context = _languagesSectionKey.currentContext;
      if (context == null) return;
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    });
  }

  List<Map<String, dynamic>> get _filteredUsers {
    final q = _userQuery.trim().toLowerCase();
    if (q.isEmpty) return _users;
    return _users.where((u) {
      final n = '${u['nom'] ?? ''} ${u['prenom'] ?? ''}'.toLowerCase();
      return n.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<CentreV2Provider>();
    final rapp = context.watch<RappelV2Provider>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: widget.appOnly
              ? 'admin_ui.shell.parametres_app'
              : 'admin_ui.shell.parametres',
          breadcrumb: const [
            AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            AdminBreadcrumbItem(labelKey: 'admin_ui.parametres.breadcrumb'),
          ],
          onRefresh: () async {
            await prov.load();
            await _loadUsers();
            await rapp.loadHistorique();
          },
        ),
        if (!widget.appOnly)
          Material(
            color: const Color(0xFFFFFFFF),
            child: TabBar(
              controller: _tab!,
              isScrollable: true,
              labelColor: AdminUiColors.primary,
              tabs: [
                Tab(text: 'admin_ui.parametres.tabs.centre'.tr()),
                Tab(text: 'admin_ui.parametres.tabs.financier'.tr()),
                Tab(text: 'admin_ui.parametres.tabs.application'.tr()),
                Tab(text: 'admin_ui.parametres.tabs.utilisateurs'.tr()),
                Tab(text: 'admin_ui.parametres.tabs.rappels'.tr()),
              ],
            ),
          ),
        Expanded(
          child: prov.loading && prov.centre.isEmpty
              ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.card)
              : widget.appOnly
                  ? _applicationTab(prov)
                  : TabBarView(
                      controller: _tab!,
                      children: [
                        _centreTab(prov),
                        _financierTab(prov),
                        _applicationTab(prov),
                        _usersTab(),
                        _rappelsTab(rapp),
                      ],
                    ),
        ),
      ],
    );
  }

  Widget _centreTab(CentreV2Provider prov) {
    if (widget.appOnly) {
      return const SizedBox.shrink();
    }
    return ListView(
      controller: _applicationScroll,
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: Stack(
            alignment: Alignment.bottomRight,
            children: [
              CircleAvatar(
                radius: 100,
                backgroundColor: AdminUiColors.tableHeader,
                child: Icon(Icons.business,
                    size: 72, color: AdminUiColors.primary),
              ),
              IconButton.filled(
                onPressed: () {},
                icon: const Icon(Icons.camera_alt_outlined, size: 18),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
                child: ProfTextField(
                    label: 'admin_v2.parametres.nom'.tr(), controller: _nom)),
            const SizedBox(width: 12),
            Expanded(
                child: ProfTextField(
                    label: 'admin_v2.parametres.slogan'.tr(),
                    controller: _slogan)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
                child: ProfTextField(
                    label: 'admin_v2.parametres.adresse'.tr(),
                    controller: _adresse)),
            const SizedBox(width: 12),
            Expanded(
                child: ProfTextField(
                    label: 'admin_v2.parametres.telephone'.tr(),
                    controller: _tel)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
                child: ProfTextField(
                    label: 'admin_v2.parametres.email'.tr(),
                    controller: _email)),
            const SizedBox(width: 12),
            Expanded(
                child: ProfTextField(
                    label: 'admin_ui.parametres.centre.website'.tr(),
                    controller: _site)),
          ],
        ),
        const SizedBox(height: 16),
        Text('admin_ui.parametres.centre.colors'.tr(),
            style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          children: List.generate(_palette.length, (i) {
            final on = _themeColorIndex == i;
            return InkWell(
              onTap: () => setState(() => _themeColorIndex = i),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _palette[i],
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: on ? AdminUiColors.primary : const Color(0x00000000),
                    width: 3,
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 24),
        ProfButton(
          label: _saving ? 'app.loading'.tr() : 'app.save'.tr(),
          onPressed: _saving ? null : () => _saveCentre(prov),
        ),
      ],
    );
  }

  Widget _financierTab(CentreV2Provider prov) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Expanded(
              child: ProfTextField(
                label: 'admin_v2.parametres.frais_inscription_defaut'.tr(),
                controller: _fraisIns,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ProfTextField(
                label: 'admin_v2.parametres.montant_mensuel_defaut'.tr(),
                controller: _mensuel,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Text('admin_ui.parametres.financier.jour_limite'.tr()),
            IconButton(
              onPressed: () {
                final v = (int.tryParse(_jourLimit.text) ?? 5) - 1;
                if (v >= 1) setState(() => _jourLimit.text = '$v');
              },
              icon: const Icon(Icons.remove),
            ),
            Text(_jourLimit.text),
            IconButton(
              onPressed: () {
                final v = (int.tryParse(_jourLimit.text) ?? 5) + 1;
                if (v <= 31) setState(() => _jourLimit.text = '$v');
              },
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        SwitchListTile(
          value: _rappels,
          onChanged: (v) => setState(() => _rappels = v),
          title: Text('admin_v2.parametres.envoi_rappels_auto'.tr()),
        ),
        ProfButton(
          label: _saving ? 'app.loading'.tr() : 'app.save'.tr(),
          onPressed: _saving ? null : () => _saveParams(prov),
        ),
      ],
    );
  }

  Widget _applicationTab(CentreV2Provider prov) {
    final themeProvider = context.watch<AdminThemeProvider>();
    final selectedCodes =
        _supportedLanguages.where((e) => e.active).map((e) => e.code).toSet();
    final defaultCode = selectedCodes.contains(_langue)
        ? _langue
        : (selectedCodes.isNotEmpty ? selectedCodes.first : 'fr');
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        DropdownButtonFormField<String>(
          key: ValueKey('lang_$defaultCode'),
          initialValue: defaultCode,
          decoration: InputDecoration(
            labelText: 'admin_v2.parametres.langue_defaut'.tr(),
          ),
          items: [
            for (final code in selectedCodes)
              DropdownMenuItem(value: code, child: Text(code.toUpperCase())),
          ],
          onChanged: (v) => setState(() => _langue = v ?? defaultCode),
        ),
        const SizedBox(height: 12),
        ProfTextField(
          label: 'admin_v2.parametres.annee_scolaire_courante'.tr(),
          controller: _annee,
        ),
        const SizedBox(height: 18),
        Container(
          key: _languagesSectionKey,
          decoration: BoxDecoration(
            color: AdminUiColors.bgCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AdminUiColors.border),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'admin_ui.parametres.app.theme_title'.tr(),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'admin_ui.parametres.app.theme_subtitle'.tr(),
                style: const TextStyle(color: AdminUiColors.textSecondary),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<ThemeMode>(
                initialValue: themeProvider.mode,
                decoration: InputDecoration(
                  labelText: 'admin_ui.parametres.app.theme_mode'.tr(),
                ),
                items: [
                  DropdownMenuItem(
                    value: ThemeMode.system,
                    child: Text('admin_ui.parametres.app.theme_system'.tr()),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.light,
                    child: Text('admin_ui.parametres.app.theme_light'.tr()),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.dark,
                    child: Text('admin_ui.parametres.app.theme_dark'.tr()),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) {
                    themeProvider.setMode(v);
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: AdminUiColors.bgCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AdminUiColors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'admin_ui.parametres.app.languages_title'.tr(),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'admin_ui.parametres.app.languages_subtitle'.tr(),
                            style: const TextStyle(
                              color: AdminUiColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: _openLanguageDialog,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text('admin_ui.parametres.app.languages_new'.tr()),
                      style: FilledButton.styleFrom(
                        backgroundColor: AdminUiColors.primary,
                        foregroundColor: const Color(0xFFFFFFFF),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'admin_ui.parametres.app.languages_total'.tr(
                      namedArgs: {'count': '${_supportedLanguages.length}'}),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AdminUiColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Table(
                    border: TableBorder.all(color: AdminUiColors.border),
                    columnWidths: const {
                      0: FixedColumnWidth(86),
                      1: FlexColumnWidth(),
                      2: FixedColumnWidth(110),
                      3: FixedColumnWidth(120),
                      4: FixedColumnWidth(130),
                    },
                    children: [
                      TableRow(
                        decoration: const BoxDecoration(
                          color: AdminUiColors.tableHeader,
                        ),
                        children: [
                          _headerCell(
                            'admin_ui.parametres.app.languages_col_flag'.tr(),
                          ),
                          _headerCell(
                            'admin_ui.parametres.app.languages_col_name'.tr(),
                          ),
                          _headerCell(
                            'admin_ui.parametres.app.languages_col_code'.tr(),
                          ),
                          _headerCell(
                            'admin_ui.parametres.app.languages_col_status'.tr(),
                          ),
                          _headerCell(
                            'admin_ui.parametres.app.languages_col_actions'
                                .tr(),
                          ),
                        ],
                      ),
                      for (final lang in _supportedLanguages)
                        TableRow(
                          children: [
                            _bodyCell(
                              Center(
                                child: Text(
                                  lang.flag,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            _bodyCell(
                              Text(
                                lang.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                            _bodyCell(
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AdminUiColors.primaryLight,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  lang.code.toUpperCase(),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AdminUiColors.primary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                            _bodyCell(
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: lang.active
                                        ? AdminUiColors.success
                                            .withValues(alpha: .14)
                                        : AdminUiColors.error
                                            .withValues(alpha: .12),
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  child: Text(
                                    lang.active
                                        ? 'admin_ui.parametres.app.languages_status_active'
                                            .tr()
                                        : 'admin_ui.parametres.app.languages_status_inactive'
                                            .tr(),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: lang.active
                                          ? const Color(0xFF047857)
                                          : const Color(0xFFB91C1C),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            _bodyCell(
                              Row(
                                children: [
                                  IconButton(
                                    tooltip:
                                        'admin_ui.parametres.app.languages_delete'
                                            .tr(),
                                    onPressed: () => _deleteLanguage(lang.code),
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: AdminUiColors.error,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text('admin_ui.parametres.app.version'.tr(namedArgs: {'v': '1.0.0'})),
        const SizedBox(height: 24),
        ProfButton(
          label: _saving ? 'app.loading'.tr() : 'app.save'.tr(),
          onPressed: _saving ? null : () => _saveParams(prov),
        ),
      ],
    );
  }

  Widget _headerCell(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFFFFFFFF),
          fontWeight: FontWeight.w700,
          fontSize: 12.5,
        ),
      ),
    );
  }

  Widget _bodyCell(Widget child) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: child,
    );
  }

  Widget _usersTab() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _userSearch,
            decoration: InputDecoration(
              hintText: 'admin_ui.parametres.users.search'.tr(),
              suffixIcon: const Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => _userQuery = v),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: _filteredUsers.length,
              itemBuilder: (_, i) {
                final u = _filteredUsers[i];
                final role = u['_role'] == 'enseignant'
                    ? 'roles.teacher'.tr()
                    : 'roles.student'.tr();
                final n = u['nom']?.toString() ?? '?';
                final letter = n.isNotEmpty ? n[0].toUpperCase() : '?';
                return ListTile(
                  leading: CircleAvatar(child: Text(letter)),
                  title: Text('${u['nom'] ?? ''} ${u['prenom'] ?? ''}'),
                  subtitle: Text(role),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        onPressed: () {},
                        child: Text('admin_ui.parametres.users.reset'.tr()),
                      ),
                      Switch(value: true, onChanged: (_) {}),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _rappelsTab(RappelV2Provider rapp) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        ProfButton(
          label: 'rappels.paiements'.tr(),
          onPressed: () async {
            final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text('app.confirm'.tr()),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: Text('app.cancel'.tr()),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text('app.confirm'.tr()),
                      ),
                    ],
                  ),
                ) ??
                false;
            if (!ok || !mounted) return;
            final res =
                await context.read<RappelV2Provider>().envoyerPaiements();
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '${res['envoyes'] ?? 0} ${'rappels.result'.tr()}',
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        ProfButton(
          label: 'rappels.absences'.tr(),
          onPressed: () async {
            final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text('app.confirm'.tr()),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: Text('app.cancel'.tr()),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text('app.confirm'.tr()),
                      ),
                    ],
                  ),
                ) ??
                false;
            if (!ok || !mounted) return;
            final res =
                await context.read<RappelV2Provider>().envoyerAbsences();
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '${res['envoyes'] ?? 0} ${'rappels.result'.tr()}',
                ),
              ),
            );
          },
        ),
        SwitchListTile(
          value: _rappels,
          onChanged: (v) => setState(() => _rappels = v),
          title: Text('admin_ui.parametres.rappels.auto'.tr()),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 320,
          child: rapp.historique.isEmpty
              ? Center(child: Text('app.empty.subtitle'.tr()))
              : AdminDataTable(
                  columns: [
                    AdminDataColumn(
                      labelKey: 'admin_ui.etudiant_detail.col_date',
                      cellBuilder: (_, row, __) =>
                          Text('${row['created_at'] ?? '-'}'),
                    ),
                    AdminDataColumn(
                      labelKey: 'admin_ui.parametres.rappels.col_type',
                      cellBuilder: (_, row, __) =>
                          Text('${row['type'] ?? '-'}'),
                    ),
                    AdminDataColumn(
                      labelKey: 'admin_ui.notifications.col_sent',
                      cellBuilder: (_, row, __) =>
                          Text('${row['envoyes_count'] ?? '-'}'),
                    ),
                    AdminDataColumn(
                      labelKey: 'admin_ui.parametres.rappels.col_errors',
                      cellBuilder: (_, row, __) =>
                          Text('${row['erreurs_count'] ?? 0}'),
                    ),
                  ],
                  rows: rapp.historique
                      .map((e) => Map<String, dynamic>.from(e))
                      .toList(),
                ),
        ),
        TextButton(
          onPressed: () => context.go('/admin/rappels/historique'),
          child: Text('rappels.historique'.tr()),
        ),
      ],
    );
  }

  List<_SupportedLanguage> _defaultLanguages() {
    return const [
      _SupportedLanguage(code: 'fr', name: 'French', flag: 'FR', active: true),
      _SupportedLanguage(code: 'en', name: 'English', flag: 'US', active: true),
      _SupportedLanguage(code: 'ar', name: 'Arabic', flag: 'SA', active: true),
    ];
  }

  List<_SupportedLanguage> _parseSupportedLanguages(Map<String, dynamic> raw) {
    dynamic source = raw['langues_supportees_json'];
    if (source is String && source.trim().isNotEmpty) {
      try {
        source = jsonDecode(source);
      } catch (_) {
        source = null;
      }
    }
    if (source is! List) return _defaultLanguages();

    final parsed = <_SupportedLanguage>[];
    for (final item in source) {
      if (item is! Map) continue;
      final map = Map<String, dynamic>.from(item);
      final code = ('${map['code'] ?? ''}').trim().toLowerCase();
      if (!RegExp(r'^[a-z]{2,5}$').hasMatch(code)) continue;
      parsed.add(
        _SupportedLanguage(
          code: code,
          name: ('${map['name'] ?? ''}').trim().isEmpty
              ? _nameFromCode(code)
              : ('${map['name']}').trim(),
          flag: ('${map['flag'] ?? ''}').trim().isEmpty
              ? _flagFromCode(code)
              : ('${map['flag']}').trim(),
          active: map['active'] != false,
        ),
      );
    }
    if (parsed.isEmpty) return _defaultLanguages();

    final deduped = <String, _SupportedLanguage>{};
    for (final lang in parsed) {
      deduped[lang.code] = lang;
    }
    return deduped.values.toList();
  }

  String _ensureSelectedLanguage(String currentCode) {
    final active = _supportedLanguages.where((e) => e.active).toList();
    if (active.any((e) => e.code == currentCode)) return currentCode;
    if (active.isNotEmpty) return active.first.code;
    return _supportedLanguages.isNotEmpty
        ? _supportedLanguages.first.code
        : 'fr';
  }

  String _nameFromCode(String code) {
    switch (code) {
      case 'fr':
        return 'French';
      case 'en':
        return 'English';
      case 'ar':
        return 'Arabic';
      default:
        return code.toUpperCase();
    }
  }

  String _flagFromCode(String code) {
    switch (code) {
      case 'fr':
        return 'FR';
      case 'en':
        return 'US';
      case 'ar':
        return 'SA';
      default:
        return code.toUpperCase();
    }
  }

  Future<void> _openLanguageDialog() async {
    final added = await showDialog<_SupportedLanguage>(
      context: context,
      builder: (_) => _LanguageDialog(
        duplicateCodes: _supportedLanguages.map((e) => e.code).toSet(),
        nameFromCode: _nameFromCode,
        flagFromCode: _flagFromCode,
      ),
    );
    if (added == null || !mounted) return;
    setState(() {
      _supportedLanguages = [..._supportedLanguages, added];
      _langue = _ensureSelectedLanguage(_langue);
    });
  }

  void _deleteLanguage(String code) {
    final existing = _supportedLanguages.where((e) => e.code != code).toList();
    if (existing.isEmpty) return;
    setState(() {
      _supportedLanguages = existing;
      _langue = _ensureSelectedLanguage(_langue);
    });
  }

  Future<void> _saveCentre(CentreV2Provider prov) async {
    setState(() => _saving = true);
    try {
      await _repo.updateCentre({
        'nom': _nom.text.trim(),
        'slogan': _slogan.text.trim(),
        'adresse': _adresse.text.trim(),
        'telephone': _tel.text.trim(),
        'email': _email.text.trim(),
        'site_web': _site.text.trim(),
      });
      await prov.load();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveParams(CentreV2Provider prov) async {
    setState(() => _saving = true);
    try {
      await _repo.updateParametres({
        'frais_inscription_defaut': double.tryParse(_fraisIns.text) ?? 0,
        'montant_mensuel_defaut': double.tryParse(_mensuel.text) ?? 0,
        'jour_limite_paiement': int.tryParse(_jourLimit.text) ?? 5,
        'envoi_rappels_auto': _rappels,
        'langue_defaut': _langue,
        'annee_scolaire_courante': _annee.text.trim(),
        'langues_supportees_json':
            _supportedLanguages.map((e) => e.toMap()).toList(),
      });
      await prov.load();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _SupportedLanguage {
  const _SupportedLanguage({
    required this.code,
    required this.name,
    required this.flag,
    required this.active,
  });

  final String code;
  final String name;
  final String flag;
  final bool active;

  Map<String, dynamic> toMap() => {
        'code': code,
        'name': name,
        'flag': flag,
        'active': active,
      };
}

class _LanguageDialog extends StatefulWidget {
  const _LanguageDialog({
    required this.duplicateCodes,
    required this.nameFromCode,
    required this.flagFromCode,
  });

  final Set<String> duplicateCodes;
  final String Function(String code) nameFromCode;
  final String Function(String code) flagFromCode;

  @override
  State<_LanguageDialog> createState() => _LanguageDialogState();
}

class _LanguageDialogState extends State<_LanguageDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _code;
  late final TextEditingController _flag;
  bool _active = true;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
    _code = TextEditingController();
    _flag = TextEditingController();
    _code.addListener(_onCodeChanged);
  }

  @override
  void dispose() {
    _code.removeListener(_onCodeChanged);
    _name.dispose();
    _code.dispose();
    _flag.dispose();
    super.dispose();
  }

  void _onCodeChanged() {
    final normalized = _code.text.trim().toLowerCase();
    if (normalized != _code.text) {
      _code.value = _code.value.copyWith(
        text: normalized,
        selection: TextSelection.collapsed(offset: normalized.length),
      );
    }
    if (normalized.length < 2) return;
    if (_name.text.trim().isEmpty) {
      _name.text = widget.nameFromCode(normalized);
    }
    if (_flag.text.trim().isEmpty) {
      _flag.text = widget.flagFromCode(normalized);
    }
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.pop(
      context,
      _SupportedLanguage(
        code: _code.text.trim().toLowerCase(),
        name: _name.text.trim(),
        flag: _flag.text.trim().toUpperCase(),
        active: _active,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('admin_ui.parametres.app.languages_dialog_title'.tr()),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                decoration: InputDecoration(
                  labelText:
                      'admin_ui.parametres.app.languages_dialog_name'.tr(),
                  hintText:
                      'admin_ui.parametres.app.languages_dialog_name_hint'.tr(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'admin_ui.parametres.app.languages_dialog_name_required'
                        .tr()
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _code,
                decoration: InputDecoration(
                  labelText:
                      'admin_ui.parametres.app.languages_dialog_code'.tr(),
                  hintText:
                      'admin_ui.parametres.app.languages_dialog_code_hint'.tr(),
                ),
                validator: (v) {
                  final value = (v ?? '').trim().toLowerCase();
                  if (!RegExp(r'^[a-z]{2,5}$').hasMatch(value)) {
                    return 'admin_ui.parametres.app.languages_dialog_code_invalid'
                        .tr();
                  }
                  if (widget.duplicateCodes.contains(value)) {
                    return 'admin_ui.parametres.app.languages_dialog_code_exists'
                        .tr();
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _flag,
                decoration: InputDecoration(
                  labelText:
                      'admin_ui.parametres.app.languages_dialog_flag'.tr(),
                  hintText:
                      'admin_ui.parametres.app.languages_dialog_flag_hint'.tr(),
                ),
              ),
              const SizedBox(height: 4),
              CheckboxListTile(
                value: _active,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'admin_ui.parametres.app.languages_dialog_active'.tr(),
                ),
                onChanged: (v) => setState(() => _active = v ?? true),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('admin_ui.parametres.app.languages_dialog_cancel'.tr()),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text('admin_ui.parametres.app.languages_dialog_submit'.tr()),
        ),
      ],
    );
  }
}
