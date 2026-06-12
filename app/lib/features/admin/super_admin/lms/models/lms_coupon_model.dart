enum LmsDiscountType { fixed, percentage }

enum LmsCouponScope { global, courseSpecific }

class LmsCouponModel {
  const LmsCouponModel({
    required this.id,
    required this.code,
    required this.discountType,
    required this.discountValue,
    required this.validFrom,
    required this.validUntil,
    required this.scope,
    this.courseId,
    required this.active,
  });

  final String id;
  final String code;
  final LmsDiscountType discountType;
  /// Montant en MAD si [discountType] == fixed ; pourcentage 0–100 si percentage.
  final double discountValue;
  final DateTime validFrom;
  final DateTime validUntil;
  final LmsCouponScope scope;
  final String? courseId;
  final bool active;

  LmsCouponModel copyWith({
    String? id,
    String? code,
    LmsDiscountType? discountType,
    double? discountValue,
    DateTime? validFrom,
    DateTime? validUntil,
    LmsCouponScope? scope,
    String? courseId,
    bool? active,
  }) {
    return LmsCouponModel(
      id: id ?? this.id,
      code: code ?? this.code,
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      validFrom: validFrom ?? this.validFrom,
      validUntil: validUntil ?? this.validUntil,
      scope: scope ?? this.scope,
      courseId: courseId ?? this.courseId,
      active: active ?? this.active,
    );
  }
}
