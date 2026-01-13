class Coupon {
  final int id;
  final String code;
  final String discountType; // 'percentage' or 'fixed'
  final double discountValue;
  final double minPurchaseAmount;
  final double? maxDiscountAmount;
  final DateTime startDate;
  final DateTime expiryDate;
  final int? usageLimit;
  final int timesUsed;
  final bool isActive;
  final bool isForVip;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Coupon({
    required this.id,
    required this.code,
    required this.discountType,
    required this.discountValue,
    required this.minPurchaseAmount,
    this.maxDiscountAmount,
    required this.startDate,
    required this.expiryDate,
    this.usageLimit,
    required this.timesUsed,
    required this.isActive,
    required this.isForVip,
    this.createdAt,
    this.updatedAt,
  });

  factory Coupon.fromJson(Map<String, dynamic> json) {
    return Coupon(
      id: json['id'] ?? 0,
      code: json['code'] ?? '',
      discountType: json['discount_type'] ?? 'percentage',
      discountValue: _parseDouble(json['discount_value']),
      minPurchaseAmount: _parseDouble(json['min_purchase_amount']),
      maxDiscountAmount: json['max_discount_amount'] != null
          ? _parseDouble(json['max_discount_amount'])
          : null,
      startDate: DateTime.tryParse(json['start_date'] ?? '') ?? DateTime.now(),
      expiryDate:
          DateTime.tryParse(json['expiry_date'] ?? '') ?? DateTime.now(),
      usageLimit: json['usage_limit'],
      timesUsed: json['times_used'] ?? 0,
      isActive: _parseBool(json['is_active']),
      isForVip: _parseBool(json['is_for_vip']),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'])
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'code': code,
      'discount_type': discountType,
      'discount_value': discountValue,
      'min_purchase_amount': minPurchaseAmount,
      'max_discount_amount': maxDiscountAmount,
      'start_date': startDate.toIso8601String(),
      'expiry_date': expiryDate.toIso8601String(),
      'usage_limit': usageLimit,
      'times_used': timesUsed,
      'is_active': isActive,
      'is_for_vip': isForVip,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  // Computed properties
  bool get isExpired => DateTime.now().isAfter(expiryDate);

  bool get isNotStarted => DateTime.now().isBefore(startDate);

  bool get isValid => isActive && !isExpired && !isNotStarted;

  bool get hasUsageLimit => usageLimit != null;

  bool get isUsageLimitReached => hasUsageLimit && timesUsed >= usageLimit!;

  bool get canBeUsed => isValid && !isUsageLimitReached;

  int get remainingUses => hasUsageLimit ? (usageLimit! - timesUsed) : -1;

  // Calculate discount amount for a given cart total
  double calculateDiscountAmount(double cartTotal) {
    if (!canBeUsed || cartTotal < minPurchaseAmount) {
      return 0.0;
    }

    if (discountType == 'percentage') {
      double discount = cartTotal * (discountValue / 100);
      if (maxDiscountAmount != null) {
        discount =
            discount > maxDiscountAmount! ? maxDiscountAmount! : discount;
      }
      return discount;
    } else {
      // Fixed discount
      return discountValue > cartTotal ? cartTotal : discountValue;
    }
  }

  // Formatted display strings
  String get formattedDiscountValue {
    if (discountType == 'percentage') {
      return '${discountValue.toStringAsFixed(0)}%';
    } else {
      return '${discountValue.toStringAsFixed(0).replaceAllMapped(
            RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
            (match) => '${match[1]},',
          )} VNĐ';
    }
  }

  String get formattedMinPurchaseAmount {
    return '${minPurchaseAmount.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (match) => '${match[1]},',
        )} VNĐ';
  }

  String get formattedMaxDiscountAmount {
    if (maxDiscountAmount == null) return '';
    return '${maxDiscountAmount!.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (match) => '${match[1]},',
        )} VNĐ';
  }

  String get formattedExpiryDate {
    return '${expiryDate.day.toString().padLeft(2, '0')}/'
        '${expiryDate.month.toString().padLeft(2, '0')}/'
        '${expiryDate.year}';
  }

  String get formattedStartDate {
    return '${startDate.day.toString().padLeft(2, '0')}/'
        '${startDate.month.toString().padLeft(2, '0')}/'
        '${startDate.year}';
  }

  String get statusDisplay {
    if (!isActive) return 'Không hoạt động';
    if (isNotStarted) return 'Chưa bắt đầu';
    if (isExpired) return 'Đã hết hạn';
    if (isUsageLimitReached) return 'Hết lượt sử dụng';
    return 'Có thể sử dụng';
  }

  String get typeDisplay {
    return isForVip ? 'Dành cho VIP' : 'Dành cho tất cả';
  }

  String get usageDisplay {
    if (!hasUsageLimit) return 'Không giới hạn';
    return '$timesUsed/${usageLimit!}';
  }

  String get discountDescription {
    String desc = 'Giảm $formattedDiscountValue';

    if (discountType == 'percentage' && maxDiscountAmount != null) {
      desc += ' (tối đa $formattedMaxDiscountAmount)';
    }

    if (minPurchaseAmount > 0) {
      desc += ' cho đơn từ $formattedMinPurchaseAmount';
    }

    return desc;
  }

  // Days until expiry
  int get daysUntilExpiry {
    final now = DateTime.now();
    if (isExpired) return 0;
    return expiryDate.difference(now).inDays;
  }

  String get expiryWarning {
    if (isExpired) return 'Đã hết hạn';

    final days = daysUntilExpiry;
    if (days == 0) return 'Hết hạn hôm nay';
    if (days == 1) return 'Hết hạn ngày mai';
    if (days <= 7) return 'Hết hạn trong $days ngày';

    return '';
  }

  bool get isExpiringSoon => daysUntilExpiry <= 7 && daysUntilExpiry > 0;

  // Create copy with updated values
  Coupon copyWith({
    int? id,
    String? code,
    String? discountType,
    double? discountValue,
    double? minPurchaseAmount,
    double? maxDiscountAmount,
    DateTime? startDate,
    DateTime? expiryDate,
    int? usageLimit,
    int? timesUsed,
    bool? isActive,
    bool? isForVip,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Coupon(
      id: id ?? this.id,
      code: code ?? this.code,
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      minPurchaseAmount: minPurchaseAmount ?? this.minPurchaseAmount,
      maxDiscountAmount: maxDiscountAmount ?? this.maxDiscountAmount,
      startDate: startDate ?? this.startDate,
      expiryDate: expiryDate ?? this.expiryDate,
      usageLimit: usageLimit ?? this.usageLimit,
      timesUsed: timesUsed ?? this.timesUsed,
      isActive: isActive ?? this.isActive,
      isForVip: isForVip ?? this.isForVip,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Helper methods
  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      return double.tryParse(value) ?? 0.0;
    }
    return 0.0;
  }

  static bool _parseBool(dynamic value) {
    if (value == null) return false;
    if (value is bool) return value;
    if (value is int) return value != 0;
    if (value is String) {
      return value.toLowerCase() == 'true' ||
          value == '1' ||
          value.toLowerCase() == 'yes';
    }
    return false;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Coupon && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'Coupon{id: $id, code: $code, discount: $formattedDiscountValue}';
  }
}

// Coupon validation result
class CouponValidationResult {
  final bool isValid;
  final double discountAmount;
  final String? message;
  final int? couponId;

  CouponValidationResult({
    required this.isValid,
    required this.discountAmount,
    this.message,
    this.couponId,
  });

  factory CouponValidationResult.fromJson(Map<String, dynamic> json) {
    return CouponValidationResult(
      isValid: json['valid'] ?? false,
      discountAmount: (json['discount_amount'] ?? 0.0).toDouble(),
      message: json['message'],
      couponId: json['coupon_id'],
    );
  }

  factory CouponValidationResult.invalid(String message) {
    return CouponValidationResult(
      isValid: false,
      discountAmount: 0.0,
      message: message,
    );
  }

  factory CouponValidationResult.valid(double discountAmount, int couponId) {
    return CouponValidationResult(
      isValid: true,
      discountAmount: discountAmount,
      couponId: couponId,
    );
  }
}

// Coupon extensions for filtering and sorting
extension CouponListExtensions on List<Coupon> {
  List<Coupon> get validCoupons => where((coupon) => coupon.canBeUsed).toList();

  List<Coupon> get activeCoupons => where((coupon) => coupon.isActive).toList();

  List<Coupon> get vipCoupons => where((coupon) => coupon.isForVip).toList();

  List<Coupon> get generalCoupons =>
      where((coupon) => !coupon.isForVip).toList();

  List<Coupon> get expiringSoon =>
      where((coupon) => coupon.isExpiringSoon).toList();

  List<Coupon> sortByExpiryDate({bool ascending = true}) {
    final sorted = [...this];
    sorted.sort((a, b) => ascending
        ? a.expiryDate.compareTo(b.expiryDate)
        : b.expiryDate.compareTo(a.expiryDate));
    return sorted;
  }

  List<Coupon> sortByDiscountValue({bool ascending = false}) {
    final sorted = [...this];
    sorted.sort((a, b) => ascending
        ? a.discountValue.compareTo(b.discountValue)
        : b.discountValue.compareTo(a.discountValue));
    return sorted;
  }

  List<Coupon> filterByMinAmount(double cartTotal) {
    return where((coupon) => cartTotal >= coupon.minPurchaseAmount).toList();
  }
}
