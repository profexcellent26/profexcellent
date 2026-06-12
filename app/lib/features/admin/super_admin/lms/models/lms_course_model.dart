import 'package:flutter/material.dart';

class LmsCourseModel {
  const LmsCourseModel({
    required this.id,
    required this.title,
    required this.categoryName,
    required this.priceMad,
    this.thumbnailColor = const Color(0xFF7C3AED),
    this.thumbnailIcon = Icons.menu_book_outlined,
  });

  final String id;
  final String title;
  final String categoryName;
  final double priceMad;
  final Color thumbnailColor;
  final IconData thumbnailIcon;
}
