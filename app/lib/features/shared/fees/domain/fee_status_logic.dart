/// Client-side fee status rules (complements server `status` and `due_date`).
class FeeStatusLogic {
  FeeStatusLogic._();

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  /// True when [dueDate] is strictly before today (local) and not null.
  static bool isPastDue(DateTime? dueDate, [DateTime? now]) {
    if (dueDate == null) return false;
    final t = _day(now ?? DateTime.now());
    return _day(dueDate).isBefore(t);
  }

  /// List / summary row: overdue if unpaid balance and past due, else server hint.
  static String accountDisplayStatus(
    String serverStatus,
    DateTime? dueDate,
    double balance,
  ) {
    if (balance <= 0.001) return 'paid';
    final s = serverStatus.toLowerCase();
    if (s == 'paid') return 'paid';
    if (isPastDue(dueDate) && balance > 0.001) return 'overdue';
    return s;
  }

  /// Per charge line badge.
  static String chargeDisplayStatus(String serverStatus, DateTime? dueDate) {
    final s = serverStatus.toLowerCase();
    if (s == 'paid') return 'paid';
    if (isPastDue(dueDate)) return 'overdue';
    return s;
  }
}
