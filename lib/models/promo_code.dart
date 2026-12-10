enum PromoDiscountType {
  percent('percent', 'Процент (%)'),
  fixed('fixed', 'Фиксированная сумма (₽)');

  final String code;
  final String label;

  const PromoDiscountType(this.code, this.label);

  static PromoDiscountType fromCode(String? code) {
    for (final type in PromoDiscountType.values) {
      if (type.code == code) return type;
    }
    return PromoDiscountType.percent;
  }
}

class PromoCode {
  final String id;
  final String code;
  final PromoDiscountType discountType;
  final int discountValue;
  final int minOrderAmount;
  final DateTime validUntil;
  final bool isActive;
  final DateTime? deletedAt;

  const PromoCode({
    required this.id,
    required this.code,
    required this.discountType,
    required this.discountValue,
    this.minOrderAmount = 0,
    required this.validUntil,
    this.isActive = true,
    this.deletedAt,
  });

  bool get isDeleted => deletedAt != null;
  bool get isExpired => validUntil.isBefore(DateTime.now());
  bool get isUsable => isActive && !isDeleted && !isExpired;

  String get formattedBenefit => discountType == PromoDiscountType.percent
      ? '-$discountValue%'
      : '-$discountValue ₽';

  PromoCode copyWith({
    String? id,
    String? code,
    PromoDiscountType? discountType,
    int? discountValue,
    int? minOrderAmount,
    DateTime? validUntil,
    bool? isActive,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return PromoCode(
      id: id ?? this.id,
      code: code ?? this.code,
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      minOrderAmount: minOrderAmount ?? this.minOrderAmount,
      validUntil: validUntil ?? this.validUntil,
      isActive: isActive ?? this.isActive,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }

  Map<String, dynamic> toJson() => {
    'code': code.trim().toUpperCase(),
    'discountType': discountType.code,
    'discountValue': discountValue,
    'minOrderAmount': minOrderAmount,
    'validUntil': validUntil.toUtc().toIso8601String(),
    'isActive': isActive,
    'deletedAt': deletedAt?.toUtc().toIso8601String(),
  };

  factory PromoCode.fromJson(Map<String, dynamic> json) {
    final rawDeleted = json['deletedAt'] as String?;
    return PromoCode(
      id: json['id'] as String? ?? '',
      code: json['code'] as String? ?? '',
      discountType: PromoDiscountType.fromCode(json['discountType'] as String?),
      discountValue: (json['discountValue'] as num?)?.toInt() ?? 0,
      minOrderAmount: (json['minOrderAmount'] as num?)?.toInt() ?? 0,
      validUntil:
          DateTime.tryParse(json['validUntil'] as String? ?? '') ??
          DateTime.now().add(const Duration(days: 30)),
      isActive: json['isActive'] as bool? ?? true,
      deletedAt: (rawDeleted == null || rawDeleted.isEmpty)
          ? null
          : DateTime.tryParse(rawDeleted),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PromoCode && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
