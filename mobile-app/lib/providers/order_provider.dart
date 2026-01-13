import 'package:flutter/foundation.dart';
import '../models/order.dart';
import '../services/api_service.dart';

class OrderProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();

  List<Order> _orders = [];
  Order? _currentOrder;
  bool _isLoading = false;
  String? _errorMessage;

  // Checkout state
  Map<String, dynamic> _checkoutData = {};
  double _shippingFee = 0.0;
  String? _selectedPaymentMethod;

  // Getters
  List<Order> get orders => List.unmodifiable(_orders);
  Order? get currentOrder => _currentOrder;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Map<String, dynamic> get checkoutData => Map.unmodifiable(_checkoutData);
  double get shippingFee => _shippingFee;
  String? get selectedPaymentMethod => _selectedPaymentMethod;

  // Filter getters - FIXED to use string comparison instead of extension
  List<Order> get pendingOrders => _orders
      .where((order) => order.status.toLowerCase() == 'pending')
      .toList();

  List<Order> get processingOrders => _orders
      .where((order) => order.status.toLowerCase() == 'processing')
      .toList();

  List<Order> get shippedOrders => _orders
      .where((order) => order.status.toLowerCase() == 'shipped')
      .toList();

  List<Order> get deliveredOrders => _orders
      .where((order) => order.status.toLowerCase() == 'delivered')
      .toList();

  List<Order> get cancelledOrders => _orders
      .where((order) => order.status.toLowerCase() == 'cancelled')
      .toList();

  // Clear error
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  // FETCH ALL ORDERS
  Future<void> fetchOrders() async {
    try {
      _setLoading(true);
      _errorMessage = null;

      debugPrint('[OrderProvider] Fetching orders');
      final response = await _apiService.get('/orders');

      final ordersData = response['orders'] as List? ?? [];

      _orders = ordersData
          .map((orderJson) => Order.fromJson(orderJson as Map<String, dynamic>))
          .toList();

      _orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      debugPrint('[OrderProvider] Fetched ${_orders.length} orders');
    } catch (e) {
      debugPrint('[OrderProvider] Error fetching orders: $e');
      _errorMessage = 'Lỗi tải đơn hàng: $e';
      // KHÔNG tạo mock orders - để user biết có lỗi
    } finally {
      _setLoading(false);
    }
  }

  // GET ORDER BY ID
  Future<Order?> getOrderById(int orderId) async {
    try {
      _setLoading(true);
      _errorMessage = null;

      debugPrint('[OrderProvider] Fetching order $orderId');

      Order? localOrder;
      for (final order in _orders) {
        if (order.id == orderId) {
          localOrder = order;
          break;
        }
      }

      if (localOrder != null) {
        _currentOrder = localOrder;
        return _currentOrder;
      }

      final response = await _apiService.get('/orders/$orderId');
      final orderData = response['data'] ?? response;
      _currentOrder = Order.fromJson(orderData as Map<String, dynamic>);

      debugPrint('[OrderProvider] Fetched order details for #$orderId');
      return _currentOrder;
    } catch (e) {
      debugPrint('[OrderProvider] Error fetching order $orderId: $e');
      _errorMessage = 'Lỗi tải chi tiết đơn hàng: $e';
      return null;
    } finally {
      _setLoading(false);
    }
  }

  // CALCULATE SHIPPING FEE
  Future<double> calculateShippingFee({
    required String city,
    required String district,
    required String ward,
    required String address,
    required double orderValue,
  }) async {
    try {
      debugPrint('[OrderProvider] Calculating shipping fee for $city');

      final response = await _apiService.post('/shipping/fee', {
        'city': city,
        'district': district,
        'ward': ward,
        'address': address,
        'orderValue': orderValue,
      });

      if (response['success'] == true) {
        _shippingFee = (response['total'] ?? 30000.0).toDouble();
        debugPrint('[OrderProvider] Shipping fee: $_shippingFee VNĐ');
        notifyListeners();
        return _shippingFee;
      } else {
        throw Exception(response['message'] ?? 'Không thể tính phí vận chuyển');
      }
    } catch (e) {
      debugPrint('[OrderProvider] Error calculating shipping fee: $e');
      _shippingFee = 30000.0; // Default shipping fee
      notifyListeners();
      return _shippingFee;
    }
  }

  // PREPARE CHECKOUT DATA - FIX: Đổi shipping_fee thành shippingFee
  void prepareCheckout({
    required List<Map<String, dynamic>> items,
    required double subtotal,
    required String address,
    required String phone,
    required String email,
    String? notes,
    double? discountAmount,
    String? couponCode,
  }) {
    _checkoutData = {
      'items': items,
      'subtotal': subtotal,
      'address': address,
      'phone': phone,
      'email': email,
      'notes': notes,
      'discount_amount': discountAmount ?? 0.0,
      'couponCode':
          couponCode, // FIX: Đổi coupon_code thành couponCode để khớp với BE
      'shippingFee': _shippingFee, // FIX: Đổi shipping_fee thành shippingFee
      'total': (subtotal + _shippingFee) - (discountAmount ?? 0.0),
    };

    debugPrint(
        '[OrderProvider] Checkout data prepared: total=${_checkoutData['total']}');
    debugPrint('[OrderProvider] Checkout data: $_checkoutData');
    notifyListeners();
  }

  // SELECT PAYMENT METHOD
  void selectPaymentMethod(String method) {
    _selectedPaymentMethod = method;
    debugPrint('[OrderProvider] Selected payment method: $method');
    notifyListeners();
  }

  // CREATE ORDER (COD) - FIX: Không tạo mock order khi có lỗi
  Future<Order?> createOrder() async {
    try {
      _setLoading(true);
      _errorMessage = null;

      debugPrint('[OrderProvider] Creating COD order');
      debugPrint('[OrderProvider] Checkout data being sent: $_checkoutData');

      final orderData = Map<String, dynamic>.from(_checkoutData);
      orderData['paymentMethod'] =
          'cod'; // FIX: Đổi payment_method thành paymentMethod

      final response = await _apiService.post('/orders', orderData);

      debugPrint('[OrderProvider] API Response: $response');

      // FIX: Kiểm tra response đúng cách
      if (response['orderId'] != null) {
        // API trả về orderId trực tiếp
        _currentOrder = Order(
          id: response['orderId'],
          userId: 0, // Sẽ được lấy từ server
          total:
              (response['total'] ?? _checkoutData['total'] ?? 0.0).toDouble(),
          shippingFee: (response['shippingFee'] ?? _shippingFee).toDouble(),
          discountAmount: (response['discountAmount'] ?? 0.0).toDouble(),
          status: response['status'] ?? 'pending',
          address: _checkoutData['address'] ?? '',
          phone: _checkoutData['phone'],
          email: _checkoutData['email'],
          paymentMethod: 'cod',
          createdAt: DateTime.now(),
          items: [],
        );

        _orders.insert(0, _currentOrder!);
        _clearCheckoutData();

        debugPrint(
            '[OrderProvider] Order created successfully: #${_currentOrder!.id}');
        return _currentOrder;
      } else if (response['success'] == true || response['order'] != null) {
        final orderJson = response['order'] ?? response['data'];
        _currentOrder = Order.fromJson(orderJson as Map<String, dynamic>);

        _orders.insert(0, _currentOrder!);
        _clearCheckoutData();

        debugPrint(
            '[OrderProvider] Order created successfully: #${_currentOrder!.id}');
        return _currentOrder;
      } else {
        throw Exception(response['message'] ?? 'Không thể tạo đơn hàng');
      }
    } catch (e) {
      debugPrint('[OrderProvider] Error creating order: $e');
      _errorMessage = 'Lỗi tạo đơn hàng: $e';

      // FIX: KHÔNG tạo mock order - trả về null để UI biết có lỗi
      return null;
    } finally {
      _setLoading(false);
    }
  }

  // CREATE MOMO PAYMENT
  Future<Map<String, dynamic>?> createMomoPayment() async {
    try {
      _setLoading(true);
      _errorMessage = null;

      debugPrint('[OrderProvider] Creating MoMo payment');

      final paymentData = {
        'amount': _checkoutData['total'],
        'orderInfo': 'Thanh toán đơn hàng Thời Trang XYZ',
        'redirectUrl': 'https://your-app.com/payment-result',
        'ipnUrl': 'https://your-backend.com/api/momo/callback',
        'orderData': _checkoutData,
      };

      final response =
          await _apiService.post('/momo/create-payment', paymentData);

      if (response['success'] == true) {
        debugPrint('[OrderProvider] MoMo payment URL: ${response['payUrl']}');
        return response;
      } else {
        throw Exception(response['message'] ?? 'Không thể tạo thanh toán MoMo');
      }
    } catch (e) {
      debugPrint('[OrderProvider] Error creating MoMo payment: $e');
      _errorMessage = 'Lỗi tạo thanh toán MoMo: $e';
      return null;
    } finally {
      _setLoading(false);
    }
  }

  // CREATE VNPAY PAYMENT
  Future<Map<String, dynamic>?> createVnpayPayment() async {
    try {
      _setLoading(true);
      _errorMessage = null;

      debugPrint('[OrderProvider] Creating VNPay payment');

      final paymentData = {
        'amount': _checkoutData['total'],
        'orderDescription': 'Thanh toán đơn hàng Thời Trang XYZ',
        'orderType': 'billpayment',
        'returnUrl': 'https://your-app.com/payment-result',
        'orderData': _checkoutData,
      };

      final response =
          await _apiService.post('/vnpay/create-payment', paymentData);

      if (response['success'] == true) {
        debugPrint('[OrderProvider] VNPay payment URL: ${response['vnpUrl']}');
        return response;
      } else {
        throw Exception(
            response['message'] ?? 'Không thể tạo thanh toán VNPay');
      }
    } catch (e) {
      debugPrint('[OrderProvider] Error creating VNPay payment: $e');
      _errorMessage = 'Lỗi tạo thanh toán VNPay: $e';
      return null;
    } finally {
      _setLoading(false);
    }
  }

  // CANCEL ORDER
  Future<bool> cancelOrder(int orderId) async {
    try {
      _setLoading(true);
      _errorMessage = null;

      debugPrint('[OrderProvider] Cancelling order $orderId');

      final response = await _apiService.put('/orders/$orderId/cancel', {});

      if (response['success'] == true || response['status'] == 'cancelled') {
        final orderIndex = _orders.indexWhere((order) => order.id == orderId);
        if (orderIndex != -1) {
          _orders[orderIndex] =
              _orders[orderIndex].copyWith(status: 'cancelled');
        }

        if (_currentOrder?.id == orderId) {
          _currentOrder = _currentOrder!.copyWith(status: 'cancelled');
        }

        debugPrint('[OrderProvider] Order $orderId cancelled successfully');
        notifyListeners();
        return true;
      } else {
        throw Exception(response['message'] ?? 'Không thể hủy đơn hàng');
      }
    } catch (e) {
      debugPrint('[OrderProvider] Error cancelling order: $e');
      _errorMessage = 'Lỗi hủy đơn hàng: $e';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // GET SHIPPING STATUS
  Future<Map<String, dynamic>?> getShippingStatus(String trackingNumber) async {
    try {
      debugPrint('[OrderProvider] Getting shipping status for $trackingNumber');

      final response =
          await _apiService.get('/shipping/status/$trackingNumber');

      if (response['success'] == true) {
        debugPrint('[OrderProvider] Shipping status: ${response['order']}');
        return response['order'];
      } else {
        throw Exception(
            response['message'] ?? 'Không thể lấy trạng thái vận chuyển');
      }
    } catch (e) {
      debugPrint('[OrderProvider] Error getting shipping status: $e');
      _errorMessage = 'Lỗi lấy trạng thái vận chuyển: $e';
      return null;
    }
  }

  // SEARCH ORDERS
  List<Order> searchOrders(String query) {
    if (query.isEmpty) return _orders;

    final lowerQuery = query.toLowerCase();
    return _orders.where((order) {
      return order.id.toString().contains(lowerQuery) ||
          order.address.toLowerCase().contains(lowerQuery) ||
          order.phone?.toLowerCase().contains(lowerQuery) == true ||
          order.items
              .any((item) => item.name.toLowerCase().contains(lowerQuery));
    }).toList();
  }

  // FILTER ORDERS BY STATUS
  List<Order> getOrdersByStatus(String status) {
    if (status.isEmpty || status == 'all') return _orders;

    return _orders
        .where((order) => order.status.toLowerCase() == status.toLowerCase())
        .toList();
  }

  // FILTER ORDERS BY DATE RANGE
  List<Order> getOrdersByDateRange(DateTime startDate, DateTime endDate) {
    return _orders
        .where((order) =>
            order.createdAt.isAfter(startDate) &&
            order.createdAt.isBefore(endDate.add(const Duration(days: 1))))
        .toList();
  }

  // GET ORDER STATISTICS
  Map<String, dynamic> getOrderStatistics() {
    final totalOrders = _orders.length;
    final totalAmount =
        _orders.fold<double>(0.0, (sum, order) => sum + order.total);
    final averageOrder = totalOrders > 0 ? totalAmount / totalOrders : 0.0;

    final statusCounts = <String, int>{};
    for (final order in _orders) {
      statusCounts[order.status] = (statusCounts[order.status] ?? 0) + 1;
    }

    return {
      'totalOrders': totalOrders,
      'totalAmount': totalAmount,
      'averageOrderValue': averageOrder,
      'statusCounts': statusCounts,
      'recentOrders': _orders.take(5).toList(),
    };
  }

  // Clear checkout data
  void _clearCheckoutData() {
    _checkoutData.clear();
    _shippingFee = 0.0;
    _selectedPaymentMethod = null;
    notifyListeners();
  }

  // Clear all data
  void clearAllData() {
    _orders.clear();
    _currentOrder = null;
    _clearCheckoutData();
    _errorMessage = null;
    notifyListeners();
  }

  // Refresh orders
  Future<void> refreshOrders() async {
    await fetchOrders();
  }

  // Get formatted checkout summary
  Map<String, String> getCheckoutSummary() {
    final subtotal = _checkoutData['subtotal'] ?? 0.0;
    final shippingFee = _checkoutData['shippingFee'] ?? 0.0;
    final discount = _checkoutData['discount_amount'] ?? 0.0;
    final total = _checkoutData['total'] ?? 0.0;

    return {
      'subtotal': _formatPrice(subtotal),
      'shippingFee': _formatPrice(shippingFee),
      'discount': _formatPrice(discount),
      'total': _formatPrice(total),
    };
  }

  // Format price helper
  String _formatPrice(double price) {
    return '${price.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (match) => '${match[1]},',
        )} VNĐ';
  }
}
