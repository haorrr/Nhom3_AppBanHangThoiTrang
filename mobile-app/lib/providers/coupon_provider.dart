import 'package:flutter/foundation.dart';
import '../models/coupon.dart';
import '../services/api_service.dart';

class CouponProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();

  List<Coupon> _availableCoupons = [];
  List<int> _claimedCouponIds = [];
  Coupon? _appliedCoupon;
  double _appliedDiscountAmount = 0.0;
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  List<Coupon> get availableCoupons => List.unmodifiable(_availableCoupons);
  List<int> get claimedCouponIds => List.unmodifiable(_claimedCouponIds);
  Coupon? get appliedCoupon => _appliedCoupon;
  double get appliedDiscountAmount => _appliedDiscountAmount;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Filtered coupon lists
  List<Coupon> get validCoupons =>
      _availableCoupons.where((coupon) => coupon.canBeUsed).toList();

  List<Coupon> get vipCoupons =>
      _availableCoupons.where((coupon) => coupon.isForVip).toList();

  List<Coupon> get generalCoupons =>
      _availableCoupons.where((coupon) => !coupon.isForVip).toList();

  List<Coupon> get expiringSoonCoupons =>
      _availableCoupons.where((coupon) => coupon.isExpiringSoon).toList();

  List<Coupon> get unclaimedCoupons => _availableCoupons
      .where((coupon) => !_claimedCouponIds.contains(coupon.id))
      .toList();

  bool get hasAppliedCoupon => _appliedCoupon != null;

  // Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  // FETCH AVAILABLE COUPONS (public endpoint)
  Future<void> fetchAvailableCoupons() async {
    try {
      _setLoading(true);
      _errorMessage = null;

      debugPrint('[CouponProvider] Fetching available coupons');
      final response = await _apiService.get('/coupons/public');

      // Backend returns: { coupons: [...] }
      final couponsData = response['coupons'] as List? ?? [];

      _availableCoupons = couponsData
          .map((couponJson) =>
              Coupon.fromJson(couponJson as Map<String, dynamic>))
          .toList();

      // Sort by expiry date
      _availableCoupons.sort((a, b) => a.expiryDate.compareTo(b.expiryDate));

      debugPrint(
          '[CouponProvider] Fetched ${_availableCoupons.length} coupons');

      // Also fetch claimed coupons
      await _fetchClaimedCoupons();
    } catch (e) {
      debugPrint('[CouponProvider] Error fetching coupons: $e');
      _errorMessage = 'Lỗi tải mã giảm giá: $e';
    } finally {
      _setLoading(false);
    }
  }

  // FETCH USER'S CLAIMED COUPONS
  Future<void> _fetchClaimedCoupons() async {
    try {
      debugPrint('[CouponProvider] Fetching claimed coupons');
      final response = await _apiService.get('/coupons/user-claims');

      // Backend returns: { claimedCoupons: [1, 2, 3, ...] }
      final claimedIds = response['claimedCoupons'] as List? ?? [];

      _claimedCouponIds = claimedIds.map((id) => id as int).toList();

      debugPrint(
          '[CouponProvider] User has claimed ${_claimedCouponIds.length} coupons');
    } catch (e) {
      debugPrint('[CouponProvider] Error fetching claimed coupons: $e');
      // Don't show error for this as it's a background operation
    }
  }

  // CLAIM A COUPON
  Future<bool> claimCoupon(Coupon coupon) async {
    try {
      _setLoading(true);
      _errorMessage = null;

      // Check if coupon can be claimed
      if (_claimedCouponIds.contains(coupon.id)) {
        _errorMessage = 'Bạn đã lấy mã giảm giá này rồi';
        return false;
      }

      if (!coupon.canBeUsed) {
        _errorMessage = 'Mã giảm giá này không thể sử dụng';
        return false;
      }

      if (coupon.isUsageLimitReached) {
        _errorMessage = 'Mã giảm giá đã hết lượt sử dụng';
        return false;
      }

      debugPrint('[CouponProvider] Claiming coupon ${coupon.code}');

      final response =
          await _apiService.post('/coupons/claim/${coupon.id}', {});

      if (response['message'] != null) {
        // Update local state
        _claimedCouponIds.add(coupon.id);

        // Update coupon usage count
        final index = _availableCoupons.indexWhere((c) => c.id == coupon.id);
        if (index != -1) {
          _availableCoupons[index] = _availableCoupons[index].copyWith(
            timesUsed: _availableCoupons[index].timesUsed + 1,
          );
        }

        debugPrint(
            '[CouponProvider] Successfully claimed coupon ${coupon.code}');
        return true;
      } else {
        throw Exception('Không thể lấy mã giảm giá');
      }
    } catch (e) {
      debugPrint('[CouponProvider] Error claiming coupon: $e');
      _errorMessage = 'Lỗi lấy mã giảm giá: $e';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // VALIDATE AND APPLY COUPON
  Future<CouponValidationResult> validateAndApplyCoupon(
      String couponCode, double cartTotal) async {
    try {
      _errorMessage = null;

      debugPrint(
          '[CouponProvider] Validating coupon: $couponCode, total: $cartTotal');

      final response = await _apiService.post('/coupons/validate', {
        'code': couponCode,
        'cartTotal': cartTotal,
      });

      final result = CouponValidationResult.fromJson(response);

      if (result.isValid) {
        // Find the coupon in our list to get full details
        final coupon = _availableCoupons.firstWhere(
          (c) => c.code.toLowerCase() == couponCode.toLowerCase(),
          orElse: () => Coupon(
            id: result.couponId ?? 0,
            code: couponCode,
            discountType: 'fixed',
            discountValue: result.discountAmount,
            minPurchaseAmount: 0,
            startDate: DateTime.now(),
            expiryDate: DateTime.now().add(const Duration(days: 30)),
            timesUsed: 0,
            isActive: true,
            isForVip: false,
          ),
        );

        _appliedCoupon = coupon;
        _appliedDiscountAmount = result.discountAmount;

        debugPrint(
            '[CouponProvider] Coupon applied: ${coupon.code}, discount: ${result.discountAmount}');
        notifyListeners();
      } else {
        _errorMessage = result.message ?? 'Mã giảm giá không hợp lệ';
        removeAppliedCoupon();
      }

      return result;
    } catch (e) {
      debugPrint('[CouponProvider] Error validating coupon: $e');
      _errorMessage = 'Lỗi xác thực mã giảm giá: $e';
      removeAppliedCoupon();
      return CouponValidationResult.invalid('Lỗi xác thực mã giảm giá');
    }
  }

  // REMOVE APPLIED COUPON
  void removeAppliedCoupon() {
    _appliedCoupon = null;
    _appliedDiscountAmount = 0.0;
    _errorMessage = null;
    debugPrint('[CouponProvider] Removed applied coupon');
    notifyListeners();
  }

  // GET APPLICABLE COUPONS for a specific cart total
  List<Coupon> getApplicableCoupons(double cartTotal,
      {bool isVipUser = false}) {
    return _availableCoupons.where((coupon) {
      // Check if coupon can be used
      if (!coupon.canBeUsed) return false;

      // Check VIP requirement
      if (coupon.isForVip && !isVipUser) return false;

      // Check minimum purchase amount
      if (cartTotal < coupon.minPurchaseAmount) return false;

      // Check if user has already claimed (only show claimable ones)
      if (_claimedCouponIds.contains(coupon.id)) return false;

      return true;
    }).toList();
  }

  // CALCULATE POTENTIAL SAVINGS for cart
  double calculatePotentialSavings(double cartTotal, {bool isVipUser = false}) {
    final applicableCoupons =
        getApplicableCoupons(cartTotal, isVipUser: isVipUser);

    if (applicableCoupons.isEmpty) return 0.0;

    return applicableCoupons
        .map((coupon) => coupon.calculateDiscountAmount(cartTotal))
        .reduce((a, b) => a > b ? a : b); // Get maximum savings
  }

  // GET BEST COUPON for a specific cart total
  Coupon? getBestCoupon(double cartTotal, {bool isVipUser = false}) {
    final applicableCoupons =
        getApplicableCoupons(cartTotal, isVipUser: isVipUser);

    if (applicableCoupons.isEmpty) return null;

    // Sort by discount amount descending
    applicableCoupons.sort((a, b) {
      final discountA = a.calculateDiscountAmount(cartTotal);
      final discountB = b.calculateDiscountAmount(cartTotal);
      return discountB.compareTo(discountA);
    });

    return applicableCoupons.first;
  }

  // SEARCH COUPONS
  List<Coupon> searchCoupons(String query) {
    if (query.isEmpty) return _availableCoupons;

    final lowerQuery = query.toLowerCase();
    return _availableCoupons.where((coupon) {
      return coupon.code.toLowerCase().contains(lowerQuery) ||
          coupon.discountDescription.toLowerCase().contains(lowerQuery);
    }).toList();
  }

  // FILTER COUPONS BY TYPE
  List<Coupon> filterCouponsByType(String type) {
    switch (type.toLowerCase()) {
      case 'percentage':
        return _availableCoupons
            .where((c) => c.discountType == 'percentage')
            .toList();
      case 'fixed':
        return _availableCoupons
            .where((c) => c.discountType == 'fixed')
            .toList();
      case 'vip':
        return vipCoupons;
      case 'general':
        return generalCoupons;
      case 'expiring':
        return expiringSoonCoupons;
      case 'valid':
        return validCoupons;
      default:
        return _availableCoupons;
    }
  }

  // CHECK IF USER CAN CLAIM COUPON
  bool canClaimCoupon(Coupon coupon) {
    return !_claimedCouponIds.contains(coupon.id) &&
        coupon.canBeUsed &&
        !coupon.isUsageLimitReached;
  }

  // GET COUPON STATISTICS
  Map<String, dynamic> getCouponStatistics() {
    final totalCoupons = _availableCoupons.length;
    final validCoupons = this.validCoupons.length;
    final claimedCount = _claimedCouponIds.length;
    final expiringSoon = expiringSoonCoupons.length;

    return {
      'totalCoupons': totalCoupons,
      'validCoupons': validCoupons,
      'claimedCoupons': claimedCount,
      'expiringSoon': expiringSoon,
      'hasAppliedCoupon': hasAppliedCoupon,
      'appliedDiscountAmount': _appliedDiscountAmount,
    };
  }

  // REFRESH COUPONS DATA
  Future<void> refreshCoupons() async {
    await fetchAvailableCoupons();
  }

  // CLEAR ALL DATA
  void clearAllData() {
    _availableCoupons.clear();
    _claimedCouponIds.clear();
    removeAppliedCoupon();
    _errorMessage = null;
    notifyListeners();
  }

  // AUTO-APPLY BEST COUPON
  Future<bool> autoApplyBestCoupon(double cartTotal,
      {bool isVipUser = false}) async {
    try {
      final bestCoupon = getBestCoupon(cartTotal, isVipUser: isVipUser);

      if (bestCoupon == null) {
        _errorMessage = 'Không có mã giảm giá phù hợp';
        return false;
      }

      final result = await validateAndApplyCoupon(bestCoupon.code, cartTotal);
      return result.isValid;
    } catch (e) {
      debugPrint('[CouponProvider] Error auto-applying coupon: $e');
      _errorMessage = 'Lỗi tự động áp dụng mã giảm giá';
      return false;
    }
  }

  // GET FORMATTED DISCOUNT AMOUNT
  String getFormattedDiscountAmount() {
    return '${_appliedDiscountAmount.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (match) => '${match[1]},',
        )} VNĐ';
  }

  // GET COUPON SUMMARY for checkout
  Map<String, dynamic>? getCouponSummary() {
    if (!hasAppliedCoupon) return null;

    return {
      'code': _appliedCoupon!.code,
      'id': _appliedCoupon!.id,
      'discountAmount': _appliedDiscountAmount,
      'formattedDiscount': getFormattedDiscountAmount(),
      'type': _appliedCoupon!.discountType,
    };
  }
}
