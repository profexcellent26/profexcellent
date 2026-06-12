import 'package:flutter/foundation.dart';

@immutable
class LibrarySettingsModel {
  const LibrarySettingsModel({
    required this.id,
    required this.schoolId,
    this.maxBooksPerStudent = 2,
    this.maxBooksPerStaff = 5,
    this.loanDurationDays = 14,
    this.finePerDay = 1.0,
    this.fineCurrency = 'MAD',
    this.reminderDaysBefore = 2,
  });

  final String id;
  final String schoolId;
  final int maxBooksPerStudent;
  final int maxBooksPerStaff;
  final int loanDurationDays;
  final double finePerDay;
  final String fineCurrency;
  final int reminderDaysBefore;

  factory LibrarySettingsModel.fromJson(Map<String, dynamic> json) {
    return LibrarySettingsModel(
      id: '${json['id'] ?? ''}',
      schoolId: '${json['school_id'] ?? ''}',
      maxBooksPerStudent:
          int.tryParse('${json['max_books_per_student'] ?? 2}') ?? 2,
      maxBooksPerStaff:
          int.tryParse('${json['max_books_per_staff'] ?? 5}') ?? 5,
      loanDurationDays:
          int.tryParse('${json['loan_duration_days'] ?? 14}') ?? 14,
      finePerDay:
          double.tryParse('${json['fine_per_day'] ?? 1.0}') ?? 1.0,
      fineCurrency: '${json['fine_currency'] ?? 'MAD'}',
      reminderDaysBefore:
          int.tryParse('${json['reminder_days_before'] ?? 2}') ?? 2,
    );
  }

  Map<String, dynamic> toJson() => {
        'max_books_per_student': maxBooksPerStudent,
        'max_books_per_staff': maxBooksPerStaff,
        'loan_duration_days': loanDurationDays,
        'fine_per_day': finePerDay,
        'fine_currency': fineCurrency,
        'reminder_days_before': reminderDaysBefore,
      };

  LibrarySettingsModel copyWith({
    int? maxBooksPerStudent,
    int? maxBooksPerStaff,
    int? loanDurationDays,
    double? finePerDay,
    String? fineCurrency,
    int? reminderDaysBefore,
  }) {
    return LibrarySettingsModel(
      id: id,
      schoolId: schoolId,
      maxBooksPerStudent:
          maxBooksPerStudent ?? this.maxBooksPerStudent,
      maxBooksPerStaff: maxBooksPerStaff ?? this.maxBooksPerStaff,
      loanDurationDays: loanDurationDays ?? this.loanDurationDays,
      finePerDay: finePerDay ?? this.finePerDay,
      fineCurrency: fineCurrency ?? this.fineCurrency,
      reminderDaysBefore:
          reminderDaysBefore ?? this.reminderDaysBefore,
    );
  }
}
