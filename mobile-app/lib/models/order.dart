import '../models/user.dart';
import '../utils/constants.dart'; // Import để dùng hàm sửa ảnh

class OrderItem {
  final int id;
  final int productId;
  final String name;
  final double price;
  final int quantity;
  final String? image;
  final String? size;
  final String? color;
  final DateTime? createdAt;

  OrderItem({
    required this.id,
    required this.productId,
    required this.name,
    required this.price,
    required this.quantity,
    this.image,
    this.size,
    this.color,
    this.createdAt,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    // SỬA: Xử lý link ảnh
    String? imageUrl;
    if (json['image'] != null) {
      imageUrl = ApiConstants.getImageUrl(json['image'].toString());
    }

    return OrderItem(
      id: json['id'] ?? 0,
      productId: json['productId'] ?? json['product_id'] ?? 0,
      name: json['name'] ?? '',
      price: _parseDouble(json['price']),
      quantity: json['quantity'] ?? 1,
      image: imageUrl, // Đã dùng link ảnh đã sửa
      size: json['size'],
      color: json['color'],
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'productId': productId,
      'name': name,
      'price': price,
      'quantity': quantity,
      'image': image,
      'size': size,
      'color': color,
      'created_at': createdAt?.toIso8601String(),
    };
  }

  double get totalPrice => price * quantity;
  String get formattedPrice => _formatPrice(price);
  String get formattedTotalPrice => _formatPrice(totalPrice);

  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  static String _formatPrice(double price) {
    return '${price.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (match) => '${match[1]},',
        )} VNĐ';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OrderItem && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'OrderItem{id: $id, name: $name, quantity: $quantity}';
  }
}

class Order {
  final int id;
  final int userId;
  final double total;
  final double? shippingFee;
  final double? discountAmount;
  final String? couponCode;
  final String status;
  final String address;
  final String? phone;
  final String? email;
  final String? notes;
  final String? paymentMethod;
  final String? paymentStatus;
  final String? trackingNumber;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final List<OrderItem> items;
  final User? user;

  Order({
    required this.id,
    required this.userId,
    required this.total,
    this.shippingFee,
    this.discountAmount,
    this.couponCode,
    required this.status,
    required this.address,
    this.phone,
    this.email,
    this.notes,
    this.paymentMethod,
    this.paymentStatus,
    this.trackingNumber,
    required this.createdAt,
    this.updatedAt,
    this.items = const [],
    this.user,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    List<OrderItem> orderItems = [];
    if (json['items'] != null) {
      final itemsList = json['items'] as List? ?? [];
      orderItems = itemsList
          .map((item) => OrderItem.fromJson(item as Map<String, dynamic>))
          .toList();
    }

    return Order(
      id: json['id'] ?? 0,
      userId: json['userId'] ?? json['user_id'] ?? 0,
      total: _parseDouble(json['total']),
      shippingFee: json['shipping_fee'] != null
          ? _parseDouble(json['shipping_fee'])
          : null,
      discountAmount: json['discount_amount'] != null
          ? _parseDouble(json['discount_amount'])
          : null,
      couponCode: json['coupon_code'],
      status: json['status'] ?? 'pending',
      address: json['address'] ?? '',
      phone: json['phone'],
      email: json['email'],
      notes: json['notes'],
      paymentMethod: json['payment_method'],
      paymentStatus: json['payment_status'],
      trackingNumber: json['tracking_number'] ?? json['trackingOrder'],
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt']) ?? DateTime.now()
          : (json['created_at'] != null
              ? DateTime.tryParse(json['created_at']) ?? DateTime.now()
              : DateTime.now()),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'])
          : (json['updated_at'] != null
              ? DateTime.tryParse(json['updated_at'])
              : null),
      items: orderItems,
      user: json['user'] != null ? User.fromJson(json['user']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'total': total,
      'shipping_fee': shippingFee,
      'discount_amount': discountAmount,
      'coupon_code': couponCode,
      'status': status,
      'address': address,
      'phone': phone,
      'email': email,
      'notes': notes,
      'payment_method': paymentMethod,
      'payment_status': paymentStatus,
      'tracking_number': trackingNumber,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'items': items.map((item) => item.toJson()).toList(),
      'user': user?.toJson(),
    };
  }

  // Computed properties
  double get subtotal => total - (shippingFee ?? 0) + (discountAmount ?? 0);
  bool get canBeCancelled => status.toLowerCase() == 'pending';
  bool get isDelivered => status.toLowerCase() == 'delivered';
  bool get isCancelled => status.toLowerCase() == 'cancelled';
  bool get isShipping => status.toLowerCase() == 'shipped';
  bool get isProcessing => status.toLowerCase() == 'processing';

  String get statusName {
    switch (status.toLowerCase()) {
      case 'pending': return 'Đang chờ xử lý';
      case 'processing': return 'Đang chuẩn bị';
      case 'shipped': return 'Đang giao';
      case 'delivered': return 'Đã giao';
      case 'cancelled': return 'Đã hủy';
      default: return status;
    }
  }

  String get paymentMethodName {
    switch (paymentMethod?.toLowerCase()) {
      case 'cod': return 'Thanh toán khi nhận hàng (COD)';
      case 'momo': return 'Thanh toán qua MoMo';
      case 'vnpay': return 'Thanh toán qua VNPay';
      default: return paymentMethod ?? 'Không xác định';
    }
  }

  String get fullAddress => address.trim().isEmpty ? 'Không xác định' : address;

  String get statusDisplay {
    switch (status.toLowerCase()) {
      case 'pending': return 'Đang xử lý';
      case 'processing': return 'Đang chuẩn bị';
      case 'shipped': return 'Đang giao';
      case 'delivered': return 'Đã giao';
      case 'cancelled': return 'Đã hủy';
      default: return status;
    }
  }

  String get paymentStatusDisplay {
    if (paymentStatus == null) return 'Chưa thanh toán';
    switch (paymentStatus!.toLowerCase()) {
      case 'pending': return 'Chờ thanh toán';
      case 'paid': return 'Đã thanh toán';
      case 'failed': return 'Thanh toán thất bại';
      case 'refunded': return 'Đã hoàn tiền';
      default: return paymentStatus!;
    }
  }

  String get formattedTotal => _formatPrice(total);
  String get formattedSubtotal => _formatPrice(subtotal);
  String get formattedShippingFee => shippingFee != null ? _formatPrice(shippingFee!) : '0 VNĐ';
  String get formattedDiscountAmount => discountAmount != null ? _formatPrice(discountAmount!) : '0 VNĐ';

  String get formattedCreatedAt =>
      '${createdAt.day.toString().padLeft(2, '0')}/'
      '${createdAt.month.toString().padLeft(2, '0')}/'
      '${createdAt.year} '
      '${createdAt.hour.toString().padLeft(2, '0')}:'
      '${createdAt.minute.toString().padLeft(2, '0')}';

  DateTime get estimatedDeliveryDate => createdAt.add(const Duration(days: 3));

  String get formattedEstimatedDelivery =>
      '${estimatedDeliveryDate.day.toString().padLeft(2, '0')}/'
      '${estimatedDeliveryDate.month.toString().padLeft(2, '0')}/'
      '${estimatedDeliveryDate.year}';

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  Order copyWith({
    int? id,
    int? userId,
    double? total,
    double? shippingFee,
    double? discountAmount,
    String? couponCode,
    String? status,
    String? address,
    String? phone,
    String? email,
    String? notes,
    String? paymentMethod,
    String? paymentStatus,
    String? trackingNumber,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<OrderItem>? items,
    User? user,
  }) {
    return Order(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      total: total ?? this.total,
      shippingFee: shippingFee ?? this.shippingFee,
      discountAmount: discountAmount ?? this.discountAmount,
      couponCode: couponCode ?? this.couponCode,
      status: status ?? this.status,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      notes: notes ?? this.notes,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      trackingNumber: trackingNumber ?? this.trackingNumber,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      items: items ?? this.items,
      user: user ?? this.user,
    );
  }

  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  static String _formatPrice(double price) {
    return '${price.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (match) => '${match[1]},',
        )} VNĐ';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Order && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'Order{id: $id, total: $total, status: $status}';
  }
}

extension OrderStatusExtension on String {
  bool get isPending => toLowerCase() == 'pending';
  bool get isProcessing => toLowerCase() == 'processing';
  bool get isShipped => toLowerCase() == 'shipped';
  bool get isDelivered => toLowerCase() == 'delivered';
  bool get isCancelled => toLowerCase() == 'cancelled';
}