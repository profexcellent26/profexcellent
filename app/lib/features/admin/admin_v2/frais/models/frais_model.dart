import 'package:easy_localization/easy_localization.dart';

enum FraisType {
  once,
  weekly,
  monthly,
  quarterly,
  biYearly,
  yearly,
}

extension FraisTypeX on FraisType {
  String get backendValue {
    switch (this) {
      case FraisType.once:
        return 'once';
      case FraisType.weekly:
        return 'weekly';
      case FraisType.monthly:
        return 'monthly';
      case FraisType.quarterly:
        return 'quarterly';
      case FraisType.biYearly:
        return 'bi_yearly';
      case FraisType.yearly:
        return 'yearly';
    }
  }

  String get labelKey {
    switch (this) {
      case FraisType.once:
        return 'admin_ui.frais.type_once';
      case FraisType.weekly:
        return 'admin_ui.frais.type_weekly';
      case FraisType.monthly:
        return 'admin_ui.frais.type_monthly';
      case FraisType.quarterly:
        return 'admin_ui.frais.type_quarterly';
      case FraisType.biYearly:
        return 'admin_ui.frais.type_bi_yearly';
      case FraisType.yearly:
        return 'admin_ui.frais.type_yearly';
    }
  }

  int get durationDays {
    switch (this) {
      case FraisType.once:
        return 1;
      case FraisType.weekly:
        return 7;
      case FraisType.monthly:
        return 30;
      case FraisType.quarterly:
        return 90;
      case FraisType.biYearly:
        return 180;
      case FraisType.yearly:
        return 365;
    }
  }

  String label() => labelKey.tr();
}

FraisType fraisTypeFromBackend(String raw) {
  switch (raw.toLowerCase().trim()) {
    case 'once':
    case 'one_time':
    case 'lifetime':
      return FraisType.once;
    case 'weekly':
      return FraisType.weekly;
    case 'quarterly':
      return FraisType.quarterly;
    case 'bi_yearly':
    case 'semester':
    case 'semesterly':
    case 'semiannual':
      return FraisType.biYearly;
    case 'yearly':
      return FraisType.yearly;
    case 'monthly':
    default:
      return FraisType.monthly;
  }
}

class FraisModel {
  const FraisModel({
    required this.id,
    required this.name,
    required this.type,
    required this.amount,
    required this.raw,
  });

  final int id;
  final String name;
  final FraisType type;
  final double amount;
  final Map<String, dynamic> raw;

  String get typeLabel => type.label();

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? 0;
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse('$value') ?? 0;
  }

  factory FraisModel.fromMap(Map<String, dynamic> map) {
    return FraisModel(
      id: _toInt(map['id']),
      name: '${map['nom'] ?? ''}'.trim(),
      type: fraisTypeFromBackend('${map['plan_type'] ?? 'monthly'}'),
      amount: _toDouble(map['prix']),
      raw: Map<String, dynamic>.from(map),
    );
  }
}

class FraisDraft {
  const FraisDraft({
    required this.name,
    required this.type,
    required this.amount,
  });

  final String name;
  final FraisType type;
  final double amount;
}
