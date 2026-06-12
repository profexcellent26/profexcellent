import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/admin/admin_v2/live_courses/data/models/live_course_model.dart';
import 'package:profexcellent/features/admin/admin_v2/live_courses/data/repositories/live_course_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/live_courses/providers/live_course_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_data_table.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';
import 'package:profexcellent/locator.dart';

class LiveCoursesListScreen extends StatefulWidget {
  const LiveCoursesListScreen({super.key});

  @override
  State<LiveCoursesListScreen> createState() => _LiveCoursesListScreenState();
}

class _LiveCoursesListScreenState extends State<LiveCoursesListScreen>
    with SingleTickerProviderStateMixin {
  final _repo = locator<LiveCourseRepository>();
  String _chip = '';
  int _liveN = 0;
  int _offlineN = 0;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _reloadAll();
    });
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _reloadAll() async {
    await Future.wait([_loadStats(), _reloadTable()]);
  }

  Future<void> _loadStats() async {
    try {
      final a = await _repo.getLiveCourses(status: 'LIVE', page: 1);
      final b = await _repo.getLiveCourses(status: 'OFFLINE', page: 1);
      final ma = a['meta'];
      final mb = b['meta'];
      if (mounted) {
        setState(() {
          _liveN = ma is Map ? (ma['total'] as num?)?.toInt() ?? 0 : 0;
          _offlineN = mb is Map ? (mb['total'] as num?)?.toInt() ?? 0 : 0;
        });
      }
    } catch (_) {}
  }

  Future<void> _reloadTable() async {
    final p = context.read<LiveCourseProvider>();
    await p.load(status: _chip.isEmpty ? null : _chip, page: 1);
  }

  String _chipStatus() {
    return _chip;
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<LiveCourseProvider>();
    final rows = prov.courses;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: 'live.title',
          breadcrumb: const [
            AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            AdminBreadcrumbItem(labelKey: 'live.title'),
          ],
          onRefresh: _reloadAll,
          actions: [
            FilledButton.icon(
              onPressed: () => context.go('/admin/live-courses/new'),
              icon: const Icon(Icons.add, size: 20),
              label: Text('live.add'.tr()),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: LayoutBuilder(
            builder: (context, c) {
              final narrow = c.maxWidth < 720;
              final cards = [
                _statCard(
                  icon: Icons.podcasts,
                  labelKey: 'live.stats.live_now',
                  value: _liveN,
                  color: const Color(0xFFDC2626),
                  pulse: true,
                  narrow: narrow,
                ),
                _statCard(
                  icon: Icons.wifi_tethering_off,
                  labelKey: 'live.status.offline',
                  value: _offlineN,
                  color: const Color(0xFF6B7280),
                  pulse: false,
                  narrow: narrow,
                ),
              ];
              if (narrow) {
                return Column(
                  children: [
                    for (final w in cards) ...[w, const SizedBox(height: 8)],
                  ],
                );
              }
              return Row(
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    Expanded(child: cards[i]),
                    if (i < cards.length - 1) const SizedBox(width: 16),
                  ],
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _filterChip('', 'admin_ui.filters.all'.tr()),
              _filterChip('LIVE', 'live.status.live'.tr()),
              _filterChip('OFFLINE', 'live.status.offline'.tr()),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: prov.loading && rows.isEmpty
                ? const ProfSkeletonLoader()
                : AdminDataTable(
                    columns: [
                      AdminDataColumn(
                        labelKey: 'live.col.num',
                        width: 48,
                        cellBuilder: (_, __, i) => Text('${i + 1}'),
                      ),
                      AdminDataColumn(
                        labelKey: 'live.col.title',
                        width: 200,
                        cellBuilder: (_, row, __) {
                          final t = '${row['thumbnail_url'] ?? ''}'.trim();
                          return Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: t.isEmpty
                                    ? Container(
                                        width: 40,
                                        height: 28,
                                        color: AdminUiColors.border,
                                      )
                                    : Image.network(
                                        t,
                                        width: 40,
                                        height: 28,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => Container(
                                          width: 40,
                                          height: 28,
                                          color: AdminUiColors.border,
                                        ),
                                      ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${row['title']}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      AdminDataColumn(
                        labelKey: 'live.col.teacher',
                        cellBuilder: (_, row, __) =>
                            Text('${row['teacher_name'] ?? ''}'),
                      ),
                      AdminDataColumn(
                        labelKey: 'live.col.niveau',
                        width: 120,
                        cellBuilder: (_, row, __) =>
                            Text('${row['niveau_nom'] ?? ''}'),
                      ),
                      AdminDataColumn(
                        labelKey: 'live.col.date',
                        width: 120,
                        cellBuilder: (_, row, __) {
                          final d = DateTime.tryParse(
                            '${row['start_date'] ?? ''}'.split(' ').first,
                          );
                          return Text(
                            d == null ? '—' : DateFormat.yMd().format(d),
                          );
                        },
                      ),
                      AdminDataColumn(
                        labelKey: 'live.col.participants',
                        width: 110,
                        cellBuilder: (_, row, __) => Text(
                          '${row['enrolled_count'] ?? 0} / ${row['max_participants'] ?? 100}',
                        ),
                      ),
                      AdminDataColumn(
                        labelKey: 'live.col.status',
                        width: 140,
                        cellBuilder: (_, row, __) {
                          final m = LiveCourseModel(raw: row);
                          return _StatusBadge(
                            model: m,
                            pulse: _pulse,
                          );
                        },
                      ),
                      AdminDataColumn(
                        labelKey: 'admin_ui.table.actions',
                        width: 260,
                        cellBuilder: (ctx, row, __) {
                          final id = '${row['id']}';
                          final st = LiveCourseModel(raw: row).status;
                          return Wrap(
                            spacing: 6,
                            children: [
                              if (st == 'OFFLINE')
                                TextButton(
                                  onPressed: () async {
                                    await prov.start(id);
                                    await _reloadAll();
                                  },
                                  child: Text('live.action.start'.tr()),
                                ),
                              if (st == 'LIVE')
                                TextButton(
                                  onPressed: () async {
                                    await prov.end(id);
                                    await _reloadAll();
                                  },
                                  child: Text(
                                    'live.action.end'.tr(),
                                    style: const TextStyle(
                                      color: Color(0xFFDC2626),
                                    ),
                                  ),
                                ),
                              TextButton(
                                onPressed: () =>
                                    context.go('/admin/live-courses/$id/edit'),
                                child: Text('live.action.edit'.tr()),
                              ),
                              TextButton(
                                onPressed: () async {
                                  final ok = await showDialog<bool>(
                                    context: ctx,
                                    builder: (c) => AlertDialog(
                                      title: Text('live.action.delete'.tr()),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(c, false),
                                          child: Text(
                                            'admin_ui.form.cancel'.tr(),
                                          ),
                                        ),
                                        FilledButton(
                                          onPressed: () =>
                                              Navigator.pop(c, true),
                                          child: Text(
                                            'live.action.delete'.tr(),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (ok == true && ctx.mounted) {
                                    await prov.delete(id);
                                    await _reloadAll();
                                  }
                                },
                                child: Text('live.action.delete'.tr()),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                    rows: rows,
                  ),
          ),
        ),
      ],
    );
  }

  Widget _statCard({
    required IconData icon,
    required String labelKey,
    required int value,
    required Color color,
    required bool pulse,
    required bool narrow,
  }) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AdminUiColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            if (pulse)
              FadeTransition(
                opacity: Tween(begin: 0.45, end: 1.0).animate(_pulse),
                child: Icon(icon, color: color, size: 28),
              )
            else
              Icon(icon, color: color, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    labelKey.tr(),
                    style: const TextStyle(
                      fontSize: 13,
                      color: AdminUiColors.sectionLabel,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$value',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String value, String label) {
    final sel = _chip == value;
    return FilterChip(
      label: Text(label),
      selected: sel,
      onSelected: (_) {
        setState(() => _chip = value);
        context.read<LiveCourseProvider>().load(
              status: _chipStatus().isEmpty ? null : _chipStatus(),
              page: 1,
            );
      },
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.model, required this.pulse});
  final LiveCourseModel model;
  final AnimationController pulse;

  @override
  Widget build(BuildContext context) {
    final bg = model.statusColor.withValues(alpha: 0.12);
    if (model.isLive) {
      return FadeTransition(
        opacity: Tween(begin: 0.65, end: 1.0).animate(pulse),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            'live.badge.live'.tr(),
            style: TextStyle(
              color: model.statusColor,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        model.statusLabel,
        style: TextStyle(
          color: model.statusColor,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}
