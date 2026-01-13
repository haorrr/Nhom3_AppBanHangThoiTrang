import 'package:flutter/foundation.dart';
import '../models/cart_item.dart';
import '../models/product.dart';
import '../services/api_service.dart';

class CartProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();

  List<CartItem> _cart = [];
  String _couponCode = '';
  double _discountAmount = 0.0;
  String? _couponId;
  bool _isLoading = false;

  // Getters
  List<CartItem> get cart => _cart;
  String get couponCode => _couponCode;
  double get discountAmount => _discountAmount;
  String? get couponId => _couponId;
  bool get isLoading => _isLoading;

  int get itemCount => _cart.fold(0, (sum, item) => sum + item.quantity);

  double get subtotal => _cart.fold(0.0, (sum, item) => sum + item.totalPrice);

  double get total => subtotal - _discountAmount;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  // Fetch cart from API
  Future<void> fetchCart() async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      debugPrint('[CartProvider] Fetching cart');
      final response = await _apiService.get('/cart');
      final cartData = response['cart'] as List? ?? [];

      debugPrint('[CartProvider] Raw cart data from API: $cartData');

      final normalizedCart = cartData
          .map((item) => _normalizeCartItem(item))
          .where((item) => item != null)
          .cast<CartItem>()
          .toList();

      _cart = normalizedCart;
      debugPrint('[CartProvider] Normalized cart: ${_cart.length} items');

      // Validate coupon if exists
      if (_couponCode.isNotEmpty) {
        await _validateCouponSilently(_couponCode, subtotal);
      }
    } catch (e) {
      debugPrint('[CartProvider] Error fetching cart: $e');
      _errorMessage = 'Lỗi tải giỏ hàng: $e';
      _cart = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  CartItem? _normalizeCartItem(Map<String, dynamic> item) {
    try {
      if (item['id'] == null && item['productId'] == null) {
        debugPrint('[CartProvider] Item thiếu id/productId: $item');
        return null;
      }

      return CartItem.fromJson(item);
    } catch (e) {
      debugPrint('[CartProvider] Error parsing cart item: $e');
      return null;
    }
  }

  // Add to cart - FIX: Support both old and new signatures
  Future<bool> addToCart(
    Product product,
    int quantity, {
    Map<String, String>? options,
    // Support old signature for backward compatibility
    String? size,
    String? color,
  }) async {
    try {
      _errorMessage = null;

      // Handle both new and old signatures
      String finalSize = '';
      String finalColor = '';

      if (options != null) {
        finalSize = options['size'] ?? '';
        finalColor = options['color'] ?? '';
      } else {
        // Fallback to old signature or use defaults
        finalSize =
            size ?? (product.sizes.isNotEmpty ? product.sizes.first : '');
        finalColor =
            color ?? (product.colors.isNotEmpty ? product.colors.first : '');
      }

      debugPrint('[CartProvider] Adding to cart: productId=${product.id}, '
          'quantity=$quantity, size=$finalSize, color=$finalColor');

      if (finalSize.isEmpty && product.sizes.isNotEmpty) {
        _errorMessage = 'Vui lòng chọn kích thước';
        notifyListeners();
        return false;
      }

      if (finalColor.isEmpty && product.colors.isNotEmpty) {
        _errorMessage = 'Vui lòng chọn màu sắc';
        notifyListeners();
        return false;
      }

      await _apiService.post('/cart', {
        'productId': product.id,
        'quantity': quantity,
        'size': finalSize,
        'color': finalColor,
      });

      // Refresh cart after adding
      await fetchCart();
      return true;
    } catch (e) {
      debugPrint('[CartProvider] Error adding to cart: $e');
      _errorMessage = 'Lỗi thêm vào giỏ hàng: $e';
      notifyListeners();
      return false;
    }
  }

  // Update quantity
  Future<bool> updateQuantity(
    int productId,
    int quantity,
    String size,
    String color,
  ) async {
    try {
      _errorMessage = null;

      debugPrint('[CartProvider] Updating quantity: productId=$productId, '
          'quantity=$quantity, size=$size, color=$color');

      if (quantity < 1) {
        _errorMessage = 'Số lượng phải lớn hơn 0';
        notifyListeners();
        return false;
      }

      await _apiService.put('/cart/$productId', {
        'quantity': quantity,
        'size': size,
        'color': color,
      });

      // Update local cart immediately for better UX
      final itemIndex = _cart.indexWhere((item) =>
          item.productId == productId &&
          item.size == size &&
          item.color == color);

      if (itemIndex != -1) {
        _cart[itemIndex] = _cart[itemIndex].copyWith(quantity: quantity);
        notifyListeners();
      }

      // Refresh cart to sync with server
      await fetchCart();
      return true;
    } catch (e) {
      debugPrint('[CartProvider] Error updating cart: $e');
      _errorMessage = 'Lỗi cập nhật giỏ hàng: $e';
      notifyListeners();
      return false;
    }
  }

  // Remove from cart
  Future<bool> removeFromCart(
    int productId,
    String size,
    String color,
  ) async {
    try {
      _errorMessage = null;

      debugPrint('[CartProvider] Removing from cart: productId=$productId, '
          'size=$size, color=$color');

      await _apiService.delete('/cart/$productId?size=$size&color=$color');

      // Remove from local cart immediately
      _cart.removeWhere((item) =>
          item.productId == productId &&
          item.size == size &&
          item.color == color);

      notifyListeners();

      // Refresh cart to sync with server
      await fetchCart();
      return true;
    } catch (e) {
      debugPrint('[CartProvider] Error removing from cart: $e');
      _errorMessage = 'Lỗi xóa sản phẩm: $e';
      notifyListeners();
      return false;
    }
  }

  // Clear cart
  Future<bool> clearCart() async {
    try {
      _errorMessage = null;

      debugPrint('[CartProvider] Clearing cart');

      await _apiService.delete('/cart');

      _cart = [];
      removeCoupon();
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('[CartProvider] Error clearing cart: $e');
      _errorMessage = 'Lỗi xóa giỏ hàng: $e';
      notifyListeners();
      return false;
    }
  }

  // Apply coupon
  Future<bool> applyCoupon(String code, double cartTotal) async {
    try {
      _errorMessage = null;

      debugPrint('[CartProvider] Applying coupon: $code, total: $cartTotal');

      final response = await _apiService.post('/coupons/validate', {
        'code': code,
        'cartTotal': cartTotal,
      });

      debugPrint('[CartProvider] Coupon validation result: $response');

      if (response['valid'] == true) {
        _couponCode = code;
        _discountAmount = (response['discount_amount'] ?? 0.0).toDouble();
        _couponId = response['coupon_id']?.toString();

        notifyListeners();
        return true;
      } else {
        _errorMessage = response['message'] ?? 'Mã giảm giá không hợp lệ';
        removeCoupon();
        return false;
      }
    } catch (e) {
      debugPrint('[CartProvider] Error applying coupon: $e');
      _errorMessage = 'Lỗi áp dụng mã giảm giá: $e';
      removeCoupon();
      return false;
    }
  }

  // Validate coupon silently (no error messages)
  Future<void> _validateCouponSilently(String code, double subtotal) async {
    try {
      debugPrint('[CartProvider] Validating coupon silently: $code');

      final response = await _apiService.post('/coupons/validate', {
        'code': code,
        'cartTotal': subtotal,
      });

      if (response['valid'] == true) {
        _couponCode = code;
        _discountAmount = (response['discount_amount'] ?? 0.0).toDouble();
        _couponId = response['coupon_id']?.toString();
      } else {
        removeCoupon();
      }
    } catch (e) {
      debugPrint('[CartProvider] Error validating coupon silently: $e');
      removeCoupon();
    }
  }

  // Remove coupon
  void removeCoupon() {
    _couponCode = '';
    _discountAmount = 0.0;
    _couponId = null;
    notifyListeners();
  }

  // Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Find cart item
  CartItem? findCartItem(int productId, String size, String color) {
    try {
      return _cart.firstWhere((item) =>
          item.productId == productId &&
          item.size == size &&
          item.color == color);
    } catch (e) {
      return null;
    }
  }

  // Check if product is in cart
  bool isInCart(int productId, String size, String color) {
    return findCartItem(productId, size, color) != null;
  }

  // Get quantity of specific item in cart
  int getItemQuantity(int productId, String size, String color) {
    final item = findCartItem(productId, size, color);
    return item?.quantity ?? 0;
  }

  // Get total quantity for a product (all variants)
  int getProductQuantity(int productId) {
    return _cart
        .where((item) => item.productId == productId)
        .fold(0, (sum, item) => sum + item.quantity);
  }

  // Cart validation
  bool get isCartValid {
    return _cart.isNotEmpty && _cart.every((item) => item.quantity > 0);
  }

  // Cart summary
  Map<String, dynamic> getCartSummary() {
    final itemCount = this.itemCount;
    final subtotalValue = subtotal;
    final discountValue = _discountAmount;
    final totalValue = total;

    return {
      'itemCount': itemCount,
      'productCount': _cart.length,
      'subtotal': subtotalValue,
      'discount': discountValue,
      'total': totalValue,
      'hasCoupon': _couponCode.isNotEmpty,
      'couponCode': _couponCode,
    };
  }

  // Format currency
  String formatCurrency(double amount) {
    return '${amount.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
        )} VNĐ';
  }

  // Get cart for checkout
  Map<String, dynamic> getCheckoutData() {
    return {
      'items': _cart.map((item) => item.toJson()).toList(),
      'subtotal': subtotal,
      'discount': _discountAmount,
      'total': total,
      'coupon': _couponCode.isNotEmpty
          ? {
              'code': _couponCode,
              'id': _couponId,
              'discount': _discountAmount,
            }
          : null,
    };
  }

  // Restore cart after login
  Future<void> restoreCart(List<Map<String, dynamic>> cartData) async {
    try {
      _cart = cartData
          .map((item) => _normalizeCartItem(item))
          .where((item) => item != null)
          .cast<CartItem>()
          .toList();

      debugPrint('[CartProvider] Restored cart: ${_cart.length} items');
      notifyListeners();
    } catch (e) {
      debugPrint('[CartProvider] Error restoring cart: $e');
    }
  }

  // Merge guest cart with user cart
  Future<void> mergeCart(List<Map<String, dynamic>> guestCartData) async {
    try {
      for (final guestItem in guestCartData) {
        final item = _normalizeCartItem(guestItem);
        if (item == null) continue;

        final existingItem =
            findCartItem(item.productId, item.size, item.color);

        if (existingItem != null) {
          // Update quantity if item exists
          await updateQuantity(
            item.productId,
            existingItem.quantity + item.quantity,
            item.size,
            item.color,
          );
        } else {
          // Add new item
          await _apiService.post('/cart', {
            'productId': item.productId,
            'quantity': item.quantity,
            'size': item.size,
            'color': item.color,
          });
        }
      }

      // Refresh cart after merge
      await fetchCart();
    } catch (e) {
      debugPrint('[CartProvider] Error merging cart: $e');
    }
  }
}
