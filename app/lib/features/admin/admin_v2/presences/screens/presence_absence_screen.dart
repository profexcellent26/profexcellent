import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/groupes_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/presences_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/presences/screens/presence_rapport_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_error_state.dart';

/// Hub Présence et absence (vue quotidienne + rapport mensuel).
class PresenceAbsenceScreen extends StatefulWidget {
  const PresenceAbsenceScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<PresenceAbsenceScreen> createState() => _PresenceAbsenceScreenState();
}

class _PresenceAbsenceScreenState extends State<PresenceAbsenceScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tc;

  @override
  void initState() {
    super.initState();
    final i = widget.initialTab.clamp(0, 1);
    _tc = TabController(length: 2, vsync: this, initialIndex: i);
    _tc.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Titre : [AdminShellScreen] — pas de fil d’Ariane / sous-titre dupliqué.
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AdminUiLayout.pageGutter,
            8,
            AdminUiLayout.pageGutter,
            0,
          ),
          child: _TabPills(controller: _tc),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: TabBarView(
            controller: _tc,
            children: [
              const DailyPresenceTab(),
              const Padding(
                padding:
                    EdgeInsets.symmetric(horizontal: AdminUiLayout.pageGutter),
                child: PresenceRapportScreen(embedded: true),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TabPills extends StatelessWidget {
  const _TabPills({required this.controller});

  final TabController controller;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _pill(context,
            index: 0,
            icon: Icons.calendar_today_outlined,
            labelKey: 'presences_absence.tab.daily'),
        const SizedBox(width: 8),
        _pill(context,
            index: 1,
            icon: Icons.description_outlined,
            labelKey: 'presences_absence.tab.monthly'),
      ],
    );
  }

  Widget _pill(BuildContext context,
      {required int index, required IconData icon, required String labelKey}) {
    final sel = controller.index == index;
    return Material(
      color: sel ? AdminUiColors.primaryLight : const Color(0x00000000),
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => controller.animateTo(index),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon,
                  size: 18,
                  color: sel
                      ? AdminUiColors.primary
                      : AdminUiColors.textSecondary),
              const SizedBox(width: 8),
              Text(
                labelKey.tr(),
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color:
                      sel ? AdminUiColors.primary : AdminUiColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DailyPresenceTab extends StatefulWidget {
  const DailyPresenceTab({super.key});

  @override
  State<DailyPresenceTab> createState() => DailyPresenceTabState();
}

class DailyPresenceTabState extends State<DailyPresenceTab> {
  final _repo = PresencesV2Repository();
  final _groupesRepo = GroupesV2Repository();
  final _search = TextEditingController();

  List<Map<String, dynamic>> _groupes = [];
  int? _groupeId;
  DateTime _day = DateTime.now();
  bool _loading = true;
  bool pdfBusy = false;
  String? _error;
  List<Map<String, dynamic>> _items = [];
  int _presents = 0;
  int _absents = 0;
  int _retards = 0;

  String get dateLabel =>
      DateFormat.yMMMMEEEEd(context.locale.toString()).format(_day);

  bool _ok(dynamic d) => d is Map && d['success'] == true;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    try {
      final g = await _groupesRepo.list(query: {'per_page': 200, 'page': 1});
      final raw = g['data'];
      final list = raw is List
          ? raw.map((e) => Map<String, dynamic>.from(e as Map)).toList()
          : <Map<String, dynamic>>[];
      if (mounted) {
        setState(() {
          _groupes = list;
          if (_groupeId == null && list.isNotEmpty) {
            _groupeId = (list.first['id'] as num?)?.toInt();
          }
        });
      }
    } catch (_) {}
    await _load();
  }

  Future<void> _load() async {
    if (_groupeId == null) {
      setState(() {
        _loading = false;
        _items = [];
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final date = DateFormat('yyyy-MM-dd').format(_day);
      final res = await _repo.jour(date: date, groupeId: _groupeId!);
      if (!_ok(res)) {
        setState(() => _error = 'app.error.server');
        return;
      }
      final data = res['data'];
      if (data is! Map) {
        setState(() => _error = 'app.error.server');
        return;
      }
      final raw = data['items'];
      final items = raw is List
          ? raw.map((e) => Map<String, dynamic>.from(e as Map)).toList()
          : <Map<String, dynamic>>[];
      setState(() {
        _presents = (data['presents'] as num?)?.toInt() ?? 0;
        _absents = (data['absents'] as num?)?.toInt() ?? 0;
        _retards = (data['retards'] as num?)?.toInt() ?? 0;
        _items = items;
      });
    } catch (_) {
      setState(() => _error = 'app.error.server');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(_day.year - 2),
      lastDate: DateTime(_day.year + 1, 12, 31),
    );
    if (d != null) {
      setState(() => _day = d);
      await _load();
    }
  }

  Future<void> exportDailyPdf() async {
    setState(() => pdfBusy = true);
    try {
      final latin = await PdfGoogleFonts.poppinsRegular();
      final doc = pw.Document();
      final rows = _filteredItems();
      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          build: (ctx) => [
            pw.Text(
              'presences_absence.daily.pdf_title'.tr(),
              style: pw.TextStyle(
                  font: latin, fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            pw.Text(dateLabel, style: pw.TextStyle(font: latin, fontSize: 10)),
            pw.SizedBox(height: 12),
            pw.TableHelper.fromTextArray(
              headers: [
                'admin_ui.etudiants.col_name'.tr(),
                'admin_ui.etudiants.col_niveau'.tr(),
                'presences_absence.col.status'.tr(),
              ],
              data: [
                for (final r in rows)
                  [
                    '${r['etudiant_nom'] ?? ''}',
                    '${r['niveau'] ?? '—'}',
                    _statutLabel(r['statut']?.toString()),
                  ],
              ],
              headerStyle: pw.TextStyle(
                  font: latin, fontWeight: pw.FontWeight.bold, fontSize: 9),
              cellStyle: pw.TextStyle(font: latin, fontSize: 8),
              headerDecoration:
                  const pw.BoxDecoration(color: PdfColors.grey300),
            ),
          ],
        ),
      );
      await Printing.layoutPdf(
          onLayout: (_) async => doc.save(), name: 'presence-jour.pdf');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('app.error.server'.tr())));
      }
    } finally {
      if (mounted) setState(() => pdfBusy = false);
    }
  }

  String _statutLabel(String? s) {
    if (s == null || s.isEmpty) return 'presences_absence.status.none'.tr();
    return 'presences_absence.status.$s'.tr();
  }

  List<Map<String, dynamic>> _filteredItems() {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return _items;
    return _items
        .where((r) => '${r['etudiant_nom'] ?? ''}'.toLowerCase().contains(q))
        .toList();
  }

  Future<void> _setStatut(Map<String, dynamic> row, String statut) async {
    final id = (row['etudiant_id'] as num?)?.toInt();
    if (id == null || _groupeId == null) return;
    final date = DateFormat('yyyy-MM-dd').format(_day);
    try {
      final res =
          await _repo.marquerJour(date: date, etudiantId: id, statut: statut);
      if (_ok(res)) {
        final n = (res['data'] as Map?)?['updated'];
        if (mounted && n == 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('presences_absence.no_seance_for_day'.tr())),
          );
        }
        await _load();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('app.error.server'.tr())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AdminUiLayout.pageGutter),
      child: _loading
          ? const Center(
              child: ProfSkeletonLoader(variant: ProfSkeletonVariant.table))
          : _error != null
              ? AdminErrorState(title: 'app.error.generic'.tr(), onRetry: _load)
              : LayoutBuilder(
                  builder: (context, c) {
                    final wide = c.maxWidth > 900;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: pdfBusy ? null : exportDailyPdf,
                                icon: pdfBusy
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Color(0xFFFFFFFF),
                                        ),
                                      )
                                    : const Icon(Icons.download_outlined,
                                        size: 20),
                                label: Text('timetable.download_pdf'.tr()),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AdminUiColors.success,
                                  foregroundColor: const Color(0xFFFFFFFF),
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: pickDate,
                                icon: const Icon(Icons.calendar_today_outlined,
                                    size: 18),
                                label: Text(dateLabel),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int>(
                          key: ValueKey('dg_$_groupeId'),
                          initialValue: _groupeId,
                          decoration: InputDecoration(
                            labelText: 'admin_ui.presences.rapport.groupe'.tr(),
                            border: const OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: [
                            for (final g in _groupes)
                              if ((g['id'] as num?) != null)
                                DropdownMenuItem<int>(
                                  value: (g['id'] as num).toInt(),
                                  child: Text('${g['nom']}'),
                                ),
                          ],
                          onChanged: (v) {
                            setState(() => _groupeId = v);
                            _load();
                          },
                        ),
                        const SizedBox(height: 16),
                        _StatCardsRow(
                            presents: _presents,
                            absents: _absents,
                            retards: _retards),
                        const SizedBox(height: 16),
                        Expanded(
                          child: wide
                              ? Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(
                                      width: 320,
                                      child: _SearchCard(
                                        controller: _search,
                                        onChanged: () => setState(() {}),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: _PresenceListCard(
                                        dateLabel: dateLabel,
                                        items: _filteredItems(),
                                        statutLabel: _statutLabel,
                                        onStatut: _setStatut,
                                      ),
                                    ),
                                  ],
                                )
                              : SingleChildScrollView(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      _SearchCard(
                                          controller: _search,
                                          onChanged: () => setState(() {})),
                                      const SizedBox(height: 16),
                                      _PresenceListCard(
                                        dateLabel: dateLabel,
                                        items: _filteredItems(),
                                        statutLabel: _statutLabel,
                                        onStatut: _setStatut,
                                        scrollable: true,
                                      ),
                                    ],
                                  ),
                                ),
                        ),
                      ],
                    );
                  },
                ),
    );
  }
}

class _StatCardsRow extends StatelessWidget {
  const _StatCardsRow(
      {required this.presents, required this.absents, required this.retards});

  final int presents;
  final int absents;
  final int retards;

  @override
  Widget build(BuildContext context) {
    String unit(int n) => n == 1
        ? 'presences_absence.stats.student_one'.tr()
        : 'presences_absence.stats.student_other'.tr();

    Widget card(String titleKey, int val, IconData icon, Color bg) {
      return _StatCard(
        titleKey: titleKey,
        value: '$val',
        unit: unit(val),
        icon: icon,
        iconBg: bg,
      );
    }

    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 720) {
          return Column(
            children: [
              card('presences_absence.stats.present_title', presents,
                  Icons.person_search, const Color(0xFF22C55E)),
              const SizedBox(height: 10),
              card('presences_absence.stats.absent_title', absents,
                  Icons.person_off_outlined, const Color(0xFFEF4444)),
              const SizedBox(height: 10),
              card('presences_absence.stats.late_title', retards,
                  Icons.schedule, const Color(0xFFF97316)),
            ],
          );
        }
        return Row(
          children: [
            Expanded(
                child: card('presences_absence.stats.present_title', presents,
                    Icons.person_search, const Color(0xFF22C55E))),
            const SizedBox(width: 12),
            Expanded(
                child: card('presences_absence.stats.absent_title', absents,
                    Icons.person_off_outlined, const Color(0xFFEF4444))),
            const SizedBox(width: 12),
            Expanded(
                child: card('presences_absence.stats.late_title', retards,
                    Icons.schedule, const Color(0xFFF97316))),
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.titleKey,
    required this.value,
    required this.unit,
    required this.icon,
    required this.iconBg,
  });

  final String titleKey;
  final String value;
  final String unit;
  final IconData icon;
  final Color iconBg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminUiColors.bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminUiColors.border),
        boxShadow: AdminUiShadows.card,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titleKey.tr(),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AdminUiColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AdminUiColors.primary,
                  ),
                ),
                Text(unit,
                    style: const TextStyle(
                        fontSize: 13, color: AdminUiColors.textSecondary)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: iconBg, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: const Color(0xFFFFFFFF), size: 26),
          ),
        ],
      ),
    );
  }
}

class _SearchCard extends StatelessWidget {
  const _SearchCard({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminUiColors.bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminUiColors.border),
        boxShadow: AdminUiShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.groups_outlined, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'presences_absence.register_title'.tr(),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            onChanged: (_) => onChanged(),
            decoration: InputDecoration(
              hintText: 'presences_absence.search_hint'.tr(),
              prefixIcon: const Icon(Icons.search),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              isDense: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _PresenceListCard extends StatelessWidget {
  const _PresenceListCard({
    required this.dateLabel,
    required this.items,
    required this.statutLabel,
    required this.onStatut,
    this.scrollable = false,
  });

  final String dateLabel;
  final List<Map<String, dynamic>> items;
  final String Function(String?) statutLabel;
  final Future<void> Function(Map<String, dynamic>, String) onStatut;
  final bool scrollable;

  Widget _buildListBody() {
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: Text(
            'presences_absence.empty_day'.tr(),
            style: const TextStyle(color: AdminUiColors.textSecondary),
          ),
        ),
      );
    }
    return ListView.separated(
      shrinkWrap: scrollable,
      physics: scrollable ? const NeverScrollableScrollPhysics() : null,
      itemCount: items.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final r = items[i];
        final st = r['statut']?.toString();
        return ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            '${r['etudiant_nom'] ?? ''}',
            style: const TextStyle(
                fontWeight: FontWeight.w600, color: AdminUiColors.primary),
          ),
          subtitle:
              Text('${r['niveau'] ?? '—'} · ${r['numero_etudiant'] ?? ''}'),
          trailing: SizedBox(
            width: 140,
            child: DropdownButtonFormField<String>(
              key: ValueKey('st_${r['etudiant_id']}_$st'),
              initialValue: st != null && st.isNotEmpty ? st : null,
              decoration: const InputDecoration(
                  isDense: true, border: OutlineInputBorder()),
              hint: Text(statutLabel(null)),
              items: [
                DropdownMenuItem(
                    value: 'present',
                    child: Text('presences_absence.status.present'.tr())),
                DropdownMenuItem(
                    value: 'absent',
                    child: Text('presences_absence.status.absent'.tr())),
                DropdownMenuItem(
                    value: 'retard',
                    child: Text('presences_absence.status.retard'.tr())),
              ],
              onChanged: (v) {
                if (v != null) onStatut(r, v);
              },
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final body = _buildListBody();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminUiColors.bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminUiColors.border),
        boxShadow: AdminUiShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.groups_outlined, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'presences_absence.list_title'
                      .tr(namedArgs: {'date': dateLabel}),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (scrollable) body else Expanded(child: body),
        ],
      ),
    );
  }
}
