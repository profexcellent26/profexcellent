import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/providers/prof_v2_provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/theme/prof_ui_theme.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_page_header.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_stat_card.dart';

class EmploiDuTempsScreen extends StatefulWidget {
  const EmploiDuTempsScreen({super.key});

  @override
  State<EmploiDuTempsScreen> createState() => _EmploiDuTempsScreenState();
}

class _EmploiDuTempsScreenState extends State<EmploiDuTempsScreen> {
  DateTime _weekStart = _getWeekStart(DateTime.now());

  static DateTime _getWeekStart(DateTime d) =>
      d.subtract(Duration(days: d.weekday - 1));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProfV2Provider>().loadSeances();
    });
  }

  void _prevWeek() =>
      setState(() => _weekStart = _weekStart.subtract(const Duration(days: 7)));
  void _nextWeek() =>
      setState(() => _weekStart = _weekStart.add(const Duration(days: 7)));

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProfV2Provider>();

    final weekDays = List.generate(7, (i) => _weekStart.add(Duration(days: i)));
    final weekEnd = weekDays.last;
    final seancesThisWeek = p.seances.where((s) {
      final d = DateTime.tryParse('${s['date'] ?? ''}');
      if (d == null) return false;
      return !d.isBefore(_weekStart) && !d.isAfter(weekEnd.add(const Duration(days: 1)));
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfPageHeader(
          title: 'Emploi du temps',
          subtitle: 'Planification hebdomadaire',
          onRefresh: () => p.loadSeances(),
          actions: [
            FilledButton.icon(
              onPressed: () => context.push('/prof/seances/new'),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Planifier'),
            ),
          ],
        ),
        // Week navigation
        ProfWhiteCard(
          padding: const EdgeInsets.symmetric(
              horizontal: ProfUiSpacing.md, vertical: ProfUiSpacing.sm),
          child: Row(
            children: [
              IconButton(
                onPressed: _prevWeek,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  _weekLabel(weekDays),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: ProfUiColors.textPrimary,
                  ),
                ),
              ),
              IconButton(
                onPressed: _nextWeek,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () =>
                    setState(() => _weekStart = _getWeekStart(DateTime.now())),
                child: const Text('Aujourd\'hui'),
              ),
            ],
          ),
        ),
        const SizedBox(height: ProfUiSpacing.sm),
        // Timetable grid
        Expanded(
          child: ProfWhiteCard(
            padding: EdgeInsets.zero,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(ProfUiRadius.lg),
              child: LayoutBuilder(
                builder: (ctx, constraints) {
                  return SingleChildScrollView(
                    child: _WeekGrid(
                      days: weekDays,
                      seances: seancesThisWeek,
                      onTap: (s) =>
                          context.push('/prof/seances/${s['id']}/edit'),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _weekLabel(List<DateTime> days) {
    final start = days.first;
    final end = days.last;
    final months = [
      '',
      'Jan',
      'Fév',
      'Mar',
      'Avr',
      'Mai',
      'Jun',
      'Jul',
      'Aoû',
      'Sep',
      'Oct',
      'Nov',
      'Déc'
    ];
    return '${start.day} ${months[start.month]} — ${end.day} ${months[end.month]} ${end.year}';
  }
}

class _WeekGrid extends StatelessWidget {
  const _WeekGrid({
    required this.days,
    required this.seances,
    required this.onTap,
  });
  final List<DateTime> days;
  final List<Map<String, dynamic>> seances;
  final void Function(Map<String, dynamic>) onTap;

  static const _dayNames = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    final now = DateTime.now();

    return Column(
      children: [
        // Header row
        Row(
          children: [
            const SizedBox(width: 60),
            for (var i = 0; i < days.length; i++)
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: _isSameDay(days[i], now)
                        ? ProfUiColors.primary
                        : ProfUiColors.primary.withValues(alpha: 0.08),
                    border: Border(
                        right: BorderSide(color: c.borderColor)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        _dayNames[i],
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _isSameDay(days[i], now)
                              ? const Color(0xFFFFFFFF)
                              : ProfUiColors.textSecondary,
                        ),
                      ),
                      Text(
                        '${days[i].day}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: _isSameDay(days[i], now)
                              ? const Color(0xFFFFFFFF)
                              : ProfUiColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        // Time rows (8h to 20h)
        for (var h = 8; h < 20; h++)
          _TimeRow(
            hour: h,
            days: days,
            seances: seances
                .where((s) {
                  final debut = '${s['heure_debut'] ?? ''}';
                  if (debut.isEmpty) return false;
                  final parts = debut.split(':');
                  if (parts.isEmpty) return false;
                  return int.tryParse(parts[0]) == h;
                })
                .toList(),
            onTap: onTap,
          ),
      ],
    );
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({
    required this.hour,
    required this.days,
    required this.seances,
    required this.onTap,
  });
  final int hour;
  final List<DateTime> days;
  final List<Map<String, dynamic>> seances;
  final void Function(Map<String, dynamic>) onTap;

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 60,
            child: Padding(
              padding: const EdgeInsets.only(right: 8, top: 4),
              child: Text(
                '${hour.toString().padLeft(2, '0')}:00',
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 11, color: c.textSecondary),
              ),
            ),
          ),
          for (var i = 0; i < days.length; i++)
            Expanded(
              child: Container(
                constraints: const BoxConstraints(minHeight: 56),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                        color: c.borderColor.withValues(alpha: 0.4)),
                    right: BorderSide(color: c.borderColor),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final s in seances.where((s) {
                      final d = DateTime.tryParse('${s['date'] ?? ''}');
                      if (d == null) return false;
                      return d.day == days[i].day &&
                          d.month == days[i].month;
                    }))
                      GestureDetector(
                        onTap: () => onTap(s),
                        child: Container(
                          margin: const EdgeInsets.all(2),
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: _seanceColor(s['statut']),
                            borderRadius:
                                BorderRadius.circular(ProfUiRadius.sm),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${s['matiere_nom'] ?? '—'}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFFFFFFF),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (s['groupe_nom'] != null)
                                Text(
                                  '${s['groupe_nom']}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Color(0xCCFFFFFF),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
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

  static Color _seanceColor(dynamic statut) {
    switch ('$statut') {
      case 'programmee':
        return const Color(0xFF4F46E5);
      case 'effectuee':
        return const Color(0xFF059669);
      case 'annulee':
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFF6B7280);
    }
  }
}
