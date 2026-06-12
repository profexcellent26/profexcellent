import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/features/admin/super_admin/providers/super_admin_provider.dart';

class SubscriptionsListScreen extends StatefulWidget {
  const SubscriptionsListScreen({super.key});

  @override
  State<SubscriptionsListScreen> createState() =>
      _SubscriptionsListScreenState();
}

class _SubscriptionsListScreenState
    extends State<SubscriptionsListScreen> {
  String? _statusFilter;
  String? _levelFilter;
  String? _subjectFilter;
  String? _schoolLevelFilter;
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load(refresh: true));
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({bool refresh = false}) {
    return context.read<SuperAdminProvider>().loadSubscriptions(
          status: _statusFilter,
          expiringInDays: _statusFilter == null ? null : null,
          refresh: refresh,
        );
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 300) {
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<SuperAdminProvider>();
    final rows = _filteredRows(prov.subscriptions);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Subscriber List'),
        automaticallyImplyLeading: false,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showManualSubSheet(prov),
        icon: const Icon(Icons.add),
        label: Text('super_admin.subscriptions.manual'.tr()),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                FilledButton.icon(
                  onPressed: _showPrintPreview,
                  icon: const Icon(Icons.print, size: 16),
                  label: const Text('Impression'),
                ),
                const SizedBox(width: AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: _showFiltersSheet,
                  icon: const Icon(Icons.filter_alt_outlined, size: 16),
                  label: const Text('Filtration'),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Rechercher...',
                      isDense: true,
                      prefixIcon: const Icon(Icons.search, size: 18),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.medium),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _load(refresh: true),
              child: ListView(
                controller: _scrollCtrl,
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  if (rows.isEmpty)
                    ProfEmptyState(
                      icon: Icons.groups_outlined,
                      title: 'Aucune inscription trouvée',
                      subtitle: 'Essayez un autre filtre',
                    )
                  else
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowColor: WidgetStatePropertyAll(
                          AppColors.primary.withValues(alpha: 0.95),
                        ),
                        headingTextStyle: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                        columns: const [
                          DataColumn(label: Text('#')),
                          DataColumn(label: Text('ID')),
                          DataColumn(label: Text('Student Name')),
                          DataColumn(label: Text('Plan Name')),
                          DataColumn(label: Text('Plan Type')),
                          DataColumn(label: Text('Enrolled Courses')),
                          DataColumn(label: Text('Starts At')),
                          DataColumn(label: Text('Expires At')),
                          DataColumn(label: Text('Price')),
                        ],
                        rows: List.generate(rows.length, (index) {
                          final r = rows[index];
                          return DataRow(cells: [
                            DataCell(Text('${index + 1}')),
                            DataCell(Text('${r['id'] ?? '—'}')),
                            DataCell(Text(_studentNameOf(r))),
                            DataCell(Text(_planNameOf(r))),
                            DataCell(Text('${r['plan_type'] ?? 'Monthly'}')),
                            DataCell(Text('${r['enrolled_courses'] ?? 0}')),
                            DataCell(Text(_shortDate(r['start_date']))),
                            DataCell(Text(_shortDate(r['end_date']))),
                            DataCell(Text(_priceMad(r))),
                          ]);
                        }),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _filteredRows(List<Map<String, dynamic>> rows) {
    final query = _searchCtrl.text.trim().toLowerCase();
    return rows.where((r) {
      final statusOk = _statusFilter == null || '${r['status'] ?? ''}' == _statusFilter;
      final levelOk = _levelFilter == null || '${r['level'] ?? ''}' == _levelFilter;
      final subjectOk = _subjectFilter == null || '${r['subject'] ?? ''}' == _subjectFilter;
      final schoolLevelOk =
          _schoolLevelFilter == null || '${r['school_level'] ?? ''}' == _schoolLevelFilter;
      if (!(statusOk && levelOk && subjectOk && schoolLevelOk)) return false;
      if (query.isEmpty) return true;
      final haystack =
          '${r['id']} ${_studentNameOf(r)} ${_planNameOf(r)} ${r['subject'] ?? ''} ${r['level'] ?? ''} ${r['school_level'] ?? ''}'
              .toLowerCase();
      return haystack.contains(query);
    }).toList();
  }

  String _studentNameOf(Map<String, dynamic> r) {
    return '${r['student_name'] ?? r['student']?['name'] ?? r['school_name'] ?? '—'}';
  }

  String _planNameOf(Map<String, dynamic> r) {
    return '${r['plan_name'] ?? r['plan']?['name'] ?? '—'}';
  }

  String _shortDate(dynamic value) {
    final dt = DateTime.tryParse('${value ?? ''}');
    if (dt == null) return '—';
    return DateFormat('dd/MM/yyyy').format(dt);
  }

  String _priceMad(Map<String, dynamic> r) {
    final direct = r['price'] ?? r['amount'] ?? r['plan_price'];
    final n = direct is num ? direct.toDouble() : double.tryParse('$direct') ?? 0;
    return '${n.toStringAsFixed(0)} MAD';
  }

  Future<void> _showFiltersSheet() async {
    String? tmpLevel = _levelFilter;
    String? tmpSubject = _subjectFilter;
    String? tmpSchoolLevel = _schoolLevelFilter;
    await showModalBottomSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Filtration des inscriptions',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<String?>(
                value: tmpLevel,
                decoration: const InputDecoration(labelText: 'Niveau'),
                items: const [
                  DropdownMenuItem(value: null, child: Text('Tous')),
                  DropdownMenuItem(value: 'beginner', child: Text('Débutant')),
                  DropdownMenuItem(value: 'intermediate', child: Text('Intermédiaire')),
                  DropdownMenuItem(value: 'advanced', child: Text('Avancé')),
                ],
                onChanged: (v) => setLocal(() => tmpLevel = v),
              ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<String?>(
                value: tmpSubject,
                decoration: const InputDecoration(labelText: 'Matière'),
                items: const [
                  DropdownMenuItem(value: null, child: Text('Toutes')),
                  DropdownMenuItem(value: 'math', child: Text('Mathématiques')),
                  DropdownMenuItem(value: 'physics', child: Text('Physique')),
                  DropdownMenuItem(value: 'informatics', child: Text('Informatique')),
                ],
                onChanged: (v) => setLocal(() => tmpSubject = v),
              ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<String?>(
                value: tmpSchoolLevel,
                decoration: const InputDecoration(labelText: 'Niveau scolaire'),
                items: const [
                  DropdownMenuItem(value: null, child: Text('Tous')),
                  DropdownMenuItem(value: 'college', child: Text('Collège')),
                  DropdownMenuItem(value: 'lycee', child: Text('Lycée')),
                  DropdownMenuItem(value: 'universite', child: Text('Université')),
                ],
                onChanged: (v) => setLocal(() => tmpSchoolLevel = v),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _levelFilter = null;
                          _subjectFilter = null;
                          _schoolLevelFilter = null;
                        });
                        Navigator.pop(ctx);
                      },
                      child: const Text('Réinitialiser'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        setState(() {
                          _levelFilter = tmpLevel;
                          _subjectFilter = tmpSubject;
                          _schoolLevelFilter = tmpSchoolLevel;
                        });
                        Navigator.pop(ctx);
                      },
                      child: const Text('Appliquer'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPrintPreview() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Impression'),
        content: const Text(
          'La liste filtrée est prête pour impression/export PDF.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  void _showManualSubSheet(SuperAdminProvider prov) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _ManualSubSheet(prov: prov),
    );
  }
}

class _ManualSubSheet extends StatefulWidget {
  const _ManualSubSheet({required this.prov});
  final SuperAdminProvider prov;

  @override
  State<_ManualSubSheet> createState() => _ManualSubSheetState();
}

class _ManualSubSheetState extends State<_ManualSubSheet> {
  final _schoolCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  DateTime _start = DateTime.now();
  DateTime _end = DateTime.now().add(const Duration(days: 365));

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd/MM/yyyy');
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.md,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'super_admin.subscriptions.manual'.tr(),
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context).colorScheme.onSurface,
              size: 16,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _schoolCtrl,
            decoration: InputDecoration(
              labelText: 'super_admin.schools.title'.tr(),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _start,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (d != null) setState(() => _start = d);
                  },
                  child: Text(fmt.format(_start)),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _end,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (d != null) setState(() => _end = d);
                  },
                  child: Text(fmt.format(_end)),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _amountCtrl,
            decoration: InputDecoration(
              labelText: 'subscription.invoice.title'.tr(),
              border: const OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _refCtrl,
            decoration: const InputDecoration(
              labelText: 'Référence',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () async {
                Navigator.pop(context);
                await widget.prov.createManualSubscription({
                  'school_id': _schoolCtrl.text.trim(),
                  'start_date': _start.toIso8601String().split('T').first,
                  'end_date': _end.toIso8601String().split('T').first,
                  'amount': double.tryParse(_amountCtrl.text) ?? 0,
                  'payment_method': 'manual',
                  'reference': _refCtrl.text.trim(),
                });
              },
              child: Text('app.confirm'.tr()),
            ),
          ),
        ],
      ),
    );
  }
}
