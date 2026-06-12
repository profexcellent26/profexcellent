import 'package:flutter/foundation.dart';

@immutable
class BookIssueModel {
  const BookIssueModel({
    required this.id,
    required this.schoolId,
    required this.bookId,
    this.bookTitle,
    this.bookCoverUrl,
    required this.borrowerId,
    required this.borrowerType,
    this.borrowerName,
    required this.issueDate,
    required this.dueDate,
    this.returnDate,
    required this.status,
    this.issuedBy,
    this.fineAmount = 0.0,
    this.finePaid = false,
    this.notes,
    this.daysOverdue = 0,
  });

  final String id;
  final String schoolId;
  final String bookId;
  final String? bookTitle;
  final String? bookCoverUrl;
  final String borrowerId;
  final String borrowerType; // student | staff
  final String? borrowerName;
  final DateTime issueDate;
  final DateTime dueDate;
  final DateTime? returnDate;
  final String status; // issued | returned | overdue | lost
  final String? issuedBy;
  final double fineAmount;
  final bool finePaid;
  final String? notes;
  final int daysOverdue;

  bool get isOverdue =>
      status == 'overdue' ||
      (status == 'issued' &&
          DateTime.now().isAfter(dueDate));

  factory BookIssueModel.fromJson(Map<String, dynamic> json) {
    return BookIssueModel(
      id: '${json['id'] ?? ''}',
      schoolId: '${json['school_id'] ?? ''}',
      bookId: '${json['book_id'] ?? ''}',
      bookTitle: json['book_title']?.toString(),
      bookCoverUrl: json['book_cover_url']?.toString(),
      borrowerId: '${json['borrower_id'] ?? ''}',
      borrowerType: '${json['borrower_type'] ?? 'student'}',
      borrowerName: json['borrower_name']?.toString(),
      issueDate: json['issue_date'] != null
          ? DateTime.tryParse(json['issue_date'].toString()) ??
              DateTime.now()
          : DateTime.now(),
      dueDate: json['due_date'] != null
          ? DateTime.tryParse(json['due_date'].toString()) ??
              DateTime.now()
          : DateTime.now(),
      returnDate: json['return_date'] != null
          ? DateTime.tryParse(json['return_date'].toString())
          : null,
      status: '${json['status'] ?? 'issued'}',
      issuedBy: json['issued_by']?.toString(),
      fineAmount:
          double.tryParse('${json['fine_amount'] ?? 0}') ?? 0.0,
      finePaid:
          json['fine_paid'] == true || json['fine_paid'] == 1,
      notes: json['notes']?.toString(),
      daysOverdue:
          int.tryParse('${json['days_overdue'] ?? 0}') ?? 0,
    );
  }
}

@immutable
class LibraryReport {
  const LibraryReport({
    this.totalIssues = 0,
    this.totalReturns = 0,
    this.overdueCount = 0,
    this.finesCollected = 0.0,
    this.activeBorrowers = 0,
    this.topBooks = const [],
  });

  final int totalIssues;
  final int totalReturns;
  final int overdueCount;
  final double finesCollected;
  final int activeBorrowers;
  final List<({String title, int count})> topBooks;

  factory LibraryReport.fromJson(Map<String, dynamic> json) {
    final raw = json['top_books'];
    final tops = <({String title, int count})>[];
    if (raw is List) {
      for (final b in raw) {
        if (b is Map) {
          tops.add((
            title: '${b['title'] ?? ''}',
            count: int.tryParse('${b['issue_count'] ?? 0}') ?? 0,
          ));
        }
      }
    }
    return LibraryReport(
      totalIssues: int.tryParse('${json['total_issues'] ?? 0}') ?? 0,
      totalReturns:
          int.tryParse('${json['total_returns'] ?? 0}') ?? 0,
      overdueCount:
          int.tryParse('${json['overdue_count'] ?? 0}') ?? 0,
      finesCollected:
          double.tryParse('${json['fines_collected'] ?? 0}') ?? 0.0,
      activeBorrowers:
          int.tryParse('${json['active_borrowers'] ?? 0}') ?? 0,
      topBooks: tops,
    );
  }
}
