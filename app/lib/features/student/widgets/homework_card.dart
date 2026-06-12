import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/homework_model.dart';

/// Homework row card for student lists.
class HomeworkCard extends StatelessWidget {
  const HomeworkCard({super.key, required this.homework, this.onTap});

  final HomeworkModel homework;
  final VoidCallback? onTap;

  Color _stripColor() {
    final st = homework.status;
    if (st == 'submitted') return Colors.green.shade600;
    final due = homework.dueDateParsed;
    if (due == null) return Colors.grey.shade400;
    final today = DateTime.now();
    final d = DateTime(due.year, due.month, due.day);
    final t = DateTime(today.year, today.month, today.day);
    if (st == 'overdue') return Colors.red.shade600;
    if (d.isBefore(t)) return Colors.red.shade600;
    if (d.year == t.year && d.month == t.month && d.day == t.day) {
      return Colors.amber.shade800;
    }
    return Colors.grey.shade400;
  }

  String _dueDateFormatted(BuildContext context) {
    final due = homework.dueDateParsed;
    if (due == null) {
      final raw = homework.dueDateYmd.trim();
      return raw.length >= 10 ? raw.substring(0, 10) : raw;
    }
    final locale = Localizations.localeOf(context).toLanguageTag();
    return DateFormat.yMMMd(locale).format(due);
  }

  String _dueRemainingLabel(BuildContext context) {
    final due = homework.dueDateParsed;
    if (due == null) return '';
    final today = DateTime.now();
    final d0 = DateTime(due.year, due.month, due.day);
    final t0 = DateTime(today.year, today.month, today.day);
    final diff = d0.difference(t0).inDays;
    if (homework.status == 'submitted') return '';
    if (diff < 0) {
      return 'Overdue by ${-diff} day${-diff == 1 ? '' : 's'}';
    }
    if (diff == 0) return 'Due today!';
    if (diff == 1) return 'Due in 1 day';
    return 'Due in $diff days';
  }

  Color _remainingColor() {
    if (homework.status == 'submitted') return Colors.green.shade700;
    final due = homework.dueDateParsed;
    if (due == null) return Colors.grey.shade600;
    final today = DateTime.now();
    final d0 = DateTime(due.year, due.month, due.day);
    final t0 = DateTime(today.year, today.month, today.day);
    final diff = d0.difference(t0).inDays;
    if (diff < 0) return Colors.red.shade700;
    if (diff == 0) return Colors.amber.shade900;
    return Colors.grey.shade700;
  }

  String _statusBadgeLabel() {
    switch (homework.status) {
      case 'submitted':
        return 'Submitted';
      case 'overdue':
        return 'Overdue';
      default:
        return 'Pending';
    }
  }

  Color _statusBadgeColorsBg() {
    switch (homework.status) {
      case 'submitted':
        return Colors.green.withValues(alpha: 0.15);
      case 'overdue':
        return Colors.red.withValues(alpha: 0.12);
      default:
        return Colors.amber.withValues(alpha: 0.18);
    }
  }

  Color _statusBadgeColorsFg() {
    switch (homework.status) {
      case 'submitted':
        return Colors.green.shade800;
      case 'overdue':
        return Colors.red.shade800;
      default:
        return Colors.amber.shade900;
    }
  }

  @override
  Widget build(BuildContext context) {
    final strip = _stripColor();
    final subject = homework.subject.trim().isEmpty ? 'Subject' : homework.subject;

    return Material(
      color: Colors.white,
      elevation: 2,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 4,
                decoration: BoxDecoration(
                  color: strip,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    bottomLeft: Radius.circular(12),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              homework.title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              subject,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (homework.teacherName.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          homework.teacherName,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.calendar_today_outlined,
                              size: 16, color: _remainingColor()),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _dueDateFormatted(context),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: _remainingColor(),
                                  ),
                                ),
                                if (_dueRemainingLabel(context).isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      _dueRemainingLabel(context),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: _remainingColor(),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Text(
                            '${homework.submissionCount}/${homework.totalStudents} submitted',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _statusBadgeColorsBg(),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _statusBadgeLabel(),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: _statusBadgeColorsFg(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
