import 'package:flutter/foundation.dart';

@immutable
class BookModel {
  const BookModel({
    required this.id,
    required this.schoolId,
    this.categoryId,
    this.categoryName,
    required this.title,
    this.author,
    this.publisher,
    this.isbn,
    this.edition,
    this.publicationYear,
    this.totalCopies = 1,
    this.availableCopies = 1,
    this.description,
    this.coverUrl,
    this.language = 'fr',
    this.locationShelf,
    this.qrCode,
    this.isDigital = false,
    this.digitalUrl,
    required this.status,
    this.createdAt,
  });

  final String id;
  final String schoolId;
  final String? categoryId;
  final String? categoryName;
  final String title;
  final String? author;
  final String? publisher;
  final String? isbn;
  final String? edition;
  final int? publicationYear;
  final int totalCopies;
  final int availableCopies;
  final String? description;
  final String? coverUrl;
  final String language;
  final String? locationShelf;
  final String? qrCode;
  final bool isDigital;
  final String? digitalUrl;
  final String status; // available | all_issued | discontinued
  final DateTime? createdAt;

  bool get isAvailable => availableCopies > 0 && status == 'available';

  factory BookModel.fromJson(Map<String, dynamic> json) {
    return BookModel(
      id: '${json['id'] ?? ''}',
      schoolId: '${json['school_id'] ?? ''}',
      categoryId: json['category_id']?.toString(),
      categoryName: json['category_name']?.toString(),
      title: '${json['title'] ?? ''}',
      author: json['author']?.toString(),
      publisher: json['publisher']?.toString(),
      isbn: json['isbn']?.toString(),
      edition: json['edition']?.toString(),
      publicationYear: json['publication_year'] != null
          ? int.tryParse('${json['publication_year']}')
          : null,
      totalCopies:
          int.tryParse('${json['total_copies'] ?? 1}') ?? 1,
      availableCopies:
          int.tryParse('${json['available_copies'] ?? 0}') ?? 0,
      description: json['description']?.toString(),
      coverUrl: json['cover_url']?.toString(),
      language: '${json['language'] ?? 'fr'}',
      locationShelf: json['location_shelf']?.toString(),
      qrCode: json['qr_code']?.toString(),
      isDigital: json['is_digital'] == true || json['is_digital'] == 1,
      digitalUrl: json['digital_url']?.toString(),
      status: '${json['status'] ?? 'available'}',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        if (categoryId != null) 'category_id': categoryId,
        if (author != null) 'author': author,
        if (publisher != null) 'publisher': publisher,
        if (isbn != null) 'isbn': isbn,
        if (edition != null) 'edition': edition,
        if (publicationYear != null) 'publication_year': publicationYear,
        'total_copies': totalCopies,
        if (description != null) 'description': description,
        if (coverUrl != null) 'cover_url': coverUrl,
        'language': language,
        if (locationShelf != null) 'location_shelf': locationShelf,
        'is_digital': isDigital,
        if (digitalUrl != null) 'digital_url': digitalUrl,
      };
}
