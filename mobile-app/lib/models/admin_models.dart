import '../utils/constants.dart';

// ==================== ADMIN PRODUCT MODEL ====================

/// AdminProduct Model - Model sản phẩm cho Admin Dashboard
class AdminProduct {
  final int id;
  final String name;
  final String? description;
  final double price;
  final double? discountPrice;
  final int stock;
  final int? categoryId;
  final String? categoryName;
  final List<String> images;
  final List<String> sizes;
  final List<String> colors;
  final String? brand;
  final double rating;
  final int reviewCount;
  final String? model3d;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  AdminProduct({
    required this.id,
    required this.name,
    this.description,
    required this.price,
    this.discountPrice,
    required this.stock,
    this.categoryId,
    this.categoryName,
    this.images = const [],
    this.sizes = const [],
    this.colors = const [],
    this.brand,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.model3d,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  double get effectivePrice => discountPrice ?? price;
  double get averageRating => rating;

  int get discountPercent {
    if (discountPrice == null || discountPrice! >= price) return 0;
    return ((price - discountPrice!) / price * 100).round();
  }

  String get stockStatus {
    if (stock <= 0) return 'out-of-stock';
    if (stock <= 10) return 'low-stock';
    return 'in-stock';
  }

  String get stockStatusLabel {
    if (stock <= 0) return 'Hết hàng';
    if (stock <= 10) return 'Sắp hết';
    return 'Còn hàng';
  }

  String get thumbnail {
    if (images.isNotEmpty) {
      return ApiConstants.getImageUrl(images.first);
    }
    return ApiConstants.placeholderImage;
  }

  List<String> get imageUrls {
    return images.map((img) => ApiConstants.getImageUrl(img)).toList();
  }

  factory AdminProduct.fromJson(Map<String, dynamic> json) {
    List<String> images = [];
    if (json['images'] != null) {
      if (json['images'] is List) {
        images = (json['images'] as List).map((e) => e.toString()).toList();
      } else if (json['images'] is String) {
        final imgStr = json['images'] as String;
        if (imgStr.isNotEmpty) {
          try {
            if (imgStr.startsWith('[')) {
              images = List<String>.from(imgStr
                  .replaceAll('[', '')
                  .replaceAll(']', '')
                  .replaceAll('"', '')
                  .split(',')
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty));
            } else {
              images = [imgStr];
            }
          } catch (_) {
            images = [imgStr];
          }
        }
      }
    }
    if (images.isEmpty && json['image'] != null) {
      images = [json['image'].toString()];
    }

    List<String> sizes = [];
    if (json['sizes'] != null) {
      if (json['sizes'] is List) {
        sizes = (json['sizes'] as List).map((e) => e.toString()).toList();
      } else if (json['sizes'] is String) {
        final sizeStr = json['sizes'] as String;
        if (sizeStr.isNotEmpty) {
          sizes = sizeStr
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();
        }
      }
    }

    List<String> colors = [];
    if (json['colors'] != null) {
      if (json['colors'] is List) {
        colors = (json['colors'] as List).map((e) => e.toString()).toList();
      } else if (json['colors'] is String) {
        final colorStr = json['colors'] as String;
        if (colorStr.isNotEmpty) {
          colors = colorStr
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();
        }
      }
    }

    return AdminProduct(
      id: json['id'] is int
          ? json['id']
          : int.tryParse(json['id'].toString()) ?? 0,
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      price: (json['price'] is num
              ? json['price'].toDouble()
              : double.tryParse(json['price']?.toString() ?? '0')) ??
          0.0,
      discountPrice: json['discount_price'] != null
          ? (json['discount_price'] is num
              ? json['discount_price'].toDouble()
              : double.tryParse(json['discount_price'].toString()))
          : null,
      stock: json['stock'] is int
          ? json['stock']
          : int.tryParse(json['stock']?.toString() ?? '0') ?? 0,
      categoryId: json['category_id'] is int
          ? json['category_id']
          : int.tryParse(json['category_id']?.toString() ?? ''),
      categoryName:
          json['category_name']?.toString() ?? json['categoryName']?.toString(),
      images: images,
      sizes: sizes,
      colors: colors,
      brand: json['brand']?.toString(),
      rating: (json['rating'] is num
              ? json['rating'].toDouble()
              : double.tryParse(json['rating']?.toString() ?? '0')) ??
          0.0,
      reviewCount: json['review_count'] is int
          ? json['review_count']
          : int.tryParse(json['review_count']?.toString() ?? '0') ?? 0,
      model3d: json['model3d']?.toString(),
      isActive: json['is_active'] == true || json['is_active'] == 1,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'price': price,
      'discount_price': discountPrice,
      'stock': stock,
      'category_id': categoryId,
      'images': images,
      'sizes': sizes,
      'colors': colors,
      'brand': brand,
      'model3d': model3d,
      'is_active': isActive,
    };
  }

  AdminProduct copyWith({
    int? id,
    String? name,
    String? description,
    double? price,
    double? discountPrice,
    int? stock,
    int? categoryId,
    String? categoryName,
    List<String>? images,
    List<String>? sizes,
    List<String>? colors,
    String? brand,
    double? rating,
    int? reviewCount,
    String? model3d,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AdminProduct(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      discountPrice: discountPrice ?? this.discountPrice,
      stock: stock ?? this.stock,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      images: images ?? this.images,
      sizes: sizes ?? this.sizes,
      colors: colors ?? this.colors,
      brand: brand ?? this.brand,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      model3d: model3d ?? this.model3d,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() => 'AdminProduct(id: $id, name: $name, stock: $stock)';
}

// ==================== ORDER MODEL ====================

class AdminOrder {
  final int id;
  final int userId;
  final String status;
  final String address;
  final String phone;
  final String email;
  final double total;
  final double subtotal;
  final double shippingFee;
  final double discountAmount;
  final int? couponId;
  final String? couponCode;
  final String? notes;
  final String? trackingOrder;
  final String paymentMethod;
  final String? paymentStatus;
  final DateTime createdAt;
  final int itemCount;
  final int totalItems;
  final List<OrderItem> items;

  AdminOrder({
    required this.id,
    required this.userId,
    required this.status,
    required this.address,
    required this.phone,
    required this.email,
    required this.total,
    required this.subtotal,
    required this.shippingFee,
    required this.discountAmount,
    this.couponId,
    this.couponCode,
    this.notes,
    this.trackingOrder,
    required this.paymentMethod,
    this.paymentStatus,
    required this.createdAt,
    this.itemCount = 0,
    this.totalItems = 0,
    this.items = const [],
  });

  factory AdminOrder.fromJson(Map<String, dynamic> json) {
    // Helper function để parse số an toàn
    double parseToDouble(dynamic value) {
      if (value == null) return 0.0;
      if (value is num) return value.toDouble();
      return double.tryParse(value.toString()) ?? 0.0;
    }

    int parseToInt(dynamic value) {
      if (value == null) return 0;
      if (value is int) return value;
      return int.tryParse(value.toString()) ?? 0;
    }

    return AdminOrder(
      id: parseToInt(json['id']),
      userId: parseToInt(json['userId'] ?? json['user_id']),
      status: json['status'] ?? 'pending',
      address: json['address'] ?? '',
      phone: json['phone'] ?? '',
      email: json['email'] ?? '',
      total: parseToDouble(json['total']),
      subtotal: parseToDouble(json['subtotal']),
      shippingFee: parseToDouble(json['shipping_fee'] ?? json['shippingFee']),
      discountAmount:
          parseToDouble(json['discount_amount'] ?? json['discountAmount']),
      couponId: parseToInt(json['coupon_id'] ?? json['couponId']),
      couponCode: json['coupon_code'] ?? json['couponCode'],
      notes: json['notes'],
      trackingOrder: json['tracking_order'] ?? json['trackingOrder'],
      paymentMethod: json['payment_method'] ?? json['paymentMethod'] ?? 'cod',
      paymentStatus: json['payment_status'] ?? json['paymentStatus'],
      createdAt: _parseDateTime(json['createdAt'] ?? json['created_at']),
      itemCount: parseToInt(json['item_count'] ?? json['itemCount']),
      totalItems: parseToInt(json['total_items'] ?? json['totalItems']),
      items: json['items'] != null
          ? (json['items'] as List).map((e) => OrderItem.fromJson(e)).toList()
          : [],
    );
  }

  /// copyWith method để update order
  AdminOrder copyWith({
    int? id,
    int? userId,
    String? status,
    String? address,
    String? phone,
    String? email,
    double? total,
    double? subtotal,
    double? shippingFee,
    double? discountAmount,
    int? couponId,
    String? couponCode,
    String? notes,
    String? trackingOrder,
    String? paymentMethod,
    String? paymentStatus,
    DateTime? createdAt,
    int? itemCount,
    int? totalItems,
    List<OrderItem>? items,
  }) {
    return AdminOrder(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      status: status ?? this.status,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      total: total ?? this.total,
      subtotal: subtotal ?? this.subtotal,
      shippingFee: shippingFee ?? this.shippingFee,
      discountAmount: discountAmount ?? this.discountAmount,
      couponId: couponId ?? this.couponId,
      couponCode: couponCode ?? this.couponCode,
      notes: notes ?? this.notes,
      trackingOrder: trackingOrder ?? this.trackingOrder,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      createdAt: createdAt ?? this.createdAt,
      itemCount: itemCount ?? this.itemCount,
      totalItems: totalItems ?? this.totalItems,
      items: items ?? this.items,
    );
  }

  String get statusLabel {
    switch (status) {
      case 'pending':
        return 'Chờ xử lý';
      case 'processing':
        return 'Đang xử lý';
      case 'shipped':
        return 'Đang giao';
      case 'delivered':
        return 'Đã giao';
      case 'cancelled':
        return 'Đã hủy';
      default:
        return status;
    }
  }

  String get formattedTotal => _formatCurrency(total);
  String get formattedSubtotal => _formatCurrency(subtotal);
  String get formattedShippingFee => _formatCurrency(shippingFee);
  String get formattedDiscount => _formatCurrency(discountAmount);
}

class OrderItem {
  final int id;
  final int productId;
  final String name;
  final double price;
  final int quantity;
  final String? size;
  final String? color;
  final String? image;

  OrderItem({
    required this.id,
    required this.productId,
    required this.name,
    required this.price,
    required this.quantity,
    this.size,
    this.color,
    this.image,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    // Helper function để parse số an toàn
    double parseToDouble(dynamic value) {
      if (value == null) return 0.0;
      if (value is num) return value.toDouble();
      return double.tryParse(value.toString()) ?? 0.0;
    }

    int parseToInt(dynamic value) {
      if (value == null) return 0;
      if (value is int) return value;
      return int.tryParse(value.toString()) ?? 0;
    }

    return OrderItem(
      id: parseToInt(json['id']),
      productId: parseToInt(json['productId'] ?? json['product_id']),
      name: json['name'] ?? 'Sản phẩm',
      price: parseToDouble(json['price']),
      quantity: parseToInt(json['quantity']),
      size: json['size'],
      color: json['color'],
      image: json['image'],
    );
  }

  double get totalPrice => price * quantity;
  String get formattedPrice => _formatCurrency(price);
  String get formattedTotalPrice => _formatCurrency(totalPrice);
}

// ==================== USER MODEL ====================

class AdminUser {
  final int id;
  final String username;
  final String email;
  final String role;
  final bool isLocked;
  final DateTime? lockedUntil;
  final double totalSpent;
  final bool isVip;

  AdminUser({
    required this.id,
    required this.username,
    required this.email,
    required this.role,
    this.isLocked = false,
    this.lockedUntil,
    this.totalSpent = 0,
    this.isVip = false,
  });

  factory AdminUser.fromJson(Map<String, dynamic> json) {
    // Helper function để parse số an toàn
    double parseToDouble(dynamic value) {
      if (value == null) return 0.0;
      if (value is num) return value.toDouble();
      return double.tryParse(value.toString()) ?? 0.0;
    }

    int parseToInt(dynamic value) {
      if (value == null) return 0;
      if (value is int) return value;
      return int.tryParse(value.toString()) ?? 0;
    }

    return AdminUser(
      id: parseToInt(json['id']),
      username: json['username'] ?? '',
      email: json['email'] ?? '',
      role: json['role'] ?? 'user',
      isLocked: json['is_locked'] == 1 || json['is_locked'] == true,
      lockedUntil: json['locked_until'] != null
          ? DateTime.tryParse(json['locked_until'].toString())
          : null,
      totalSpent: parseToDouble(json['total_spent']),
      isVip: json['is_vip'] == 1 || json['is_vip'] == true,
    );
  }

  String get formattedTotalSpent => _formatCurrency(totalSpent);

  String get statusLabel {
    if (isLocked) return 'Bị khóa';
    return 'Hoạt động';
  }

  String get roleLabel {
    switch (role) {
      case 'admin':
        return 'Admin';
      case 'user':
        return 'Người dùng';
      default:
        return role;
    }
  }
}

// ==================== COUPON MODEL ====================

class AdminCoupon {
  final int id;
  final String code;
  final String discountType;
  final double discountValue;
  final double minPurchaseAmount;
  final double? maxDiscountAmount;
  final DateTime startDate;
  final DateTime expiryDate;
  final int? usageLimit;
  final int timesUsed;
  final bool isActive;
  final bool isForVip;

  AdminCoupon({
    required this.id,
    required this.code,
    required this.discountType,
    required this.discountValue,
    required this.minPurchaseAmount,
    this.maxDiscountAmount,
    required this.startDate,
    required this.expiryDate,
    this.usageLimit,
    this.timesUsed = 0,
    this.isActive = true,
    this.isForVip = false,
  });

  factory AdminCoupon.fromJson(Map<String, dynamic> json) {
    // Helper function để parse số an toàn
    double parseToDouble(dynamic value) {
      if (value == null) return 0.0;
      if (value is num) return value.toDouble();
      return double.tryParse(value.toString()) ?? 0.0;
    }

    return AdminCoupon(
      id: json['id'] ?? 0,
      code: json['code'] ?? '',
      discountType: json['discount_type'] ?? 'percentage',
      discountValue: parseToDouble(json['discount_value']),
      minPurchaseAmount: parseToDouble(json['min_purchase_amount']),
      maxDiscountAmount: json['max_discount_amount'] != null
          ? parseToDouble(json['max_discount_amount'])
          : null,
      startDate: _parseDateTime(json['start_date']),
      expiryDate: _parseDateTime(json['expiry_date']),
      usageLimit: json['usage_limit'],
      timesUsed: json['times_used'] ?? 0,
      isActive: json['is_active'] == 1 || json['is_active'] == true,
      isForVip: json['is_for_vip'] == 1 || json['is_for_vip'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'code': code,
      'discount_type': discountType,
      'discount_value': discountValue,
      'min_purchase_amount': minPurchaseAmount,
      'max_discount_amount': maxDiscountAmount,
      'start_date': startDate.toIso8601String(),
      'expiry_date': expiryDate.toIso8601String(),
      'usage_limit': usageLimit,
      'is_active': isActive,
      'is_for_vip': isForVip,
    };
  }

  String get discountTypeLabel {
    switch (discountType) {
      case 'percentage':
        return 'Phần trăm';
      case 'fixed_amount':
      case 'fixed':
        return 'Số tiền cố định';
      default:
        return discountType;
    }
  }

  String get formattedDiscountValue {
    if (discountType == 'percentage') {
      return '${discountValue.toStringAsFixed(0)}%';
    }
    return _formatCurrency(discountValue);
  }

  String get formattedMinPurchase => _formatCurrency(minPurchaseAmount);

  String get formattedMaxDiscount {
    if (maxDiscountAmount == null) return 'Không giới hạn';
    return _formatCurrency(maxDiscountAmount!);
  }

  bool get isExpired => DateTime.now().isAfter(expiryDate);
  bool get isNotStarted => DateTime.now().isBefore(startDate);

  String get statusLabel {
    if (!isActive) return 'Tắt';
    if (isExpired) return 'Hết hạn';
    if (isNotStarted) return 'Chưa bắt đầu';
    return 'Hoạt động';
  }

  String get usageText {
    if (usageLimit == null) return '$timesUsed / ∞';
    return '$timesUsed / $usageLimit';
  }
}

// ==================== POST MODEL ====================

class AdminPost {
  final int id;
  final String title;
  final String content;
  final String? image;
  final String author;
  final int? authorId;
  final DateTime createdAt;
  final List<PostComment> comments;

  AdminPost({
    required this.id,
    required this.title,
    required this.content,
    this.image,
    required this.author,
    this.authorId,
    required this.createdAt,
    this.comments = const [],
  });

  factory AdminPost.fromJson(Map<String, dynamic> json) {
    return AdminPost(
      id: json['id'] ?? 0,
      title: json['title'] ?? '',
      content: json['content'] ?? '',
      image: json['image'],
      author: json['author'] ?? 'Admin',
      authorId: json['authorId'] ?? json['author_id'],
      createdAt: _parseDateTime(json['createdAt'] ?? json['created_at']),
      comments: json['comments'] != null
          ? (json['comments'] as List)
              .map((e) => PostComment.fromJson(e))
              .toList()
          : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'content': content,
      'image': image,
    };
  }

  String get shortContent {
    if (content.length <= 100) return content;
    return '${content.substring(0, 100)}...';
  }
}

class PostComment {
  final int id;
  final String content;
  final String author;
  final int? parentId;
  final DateTime createdAt;
  final List<PostComment> replies;

  PostComment({
    required this.id,
    required this.content,
    required this.author,
    this.parentId,
    required this.createdAt,
    this.replies = const [],
  });

  factory PostComment.fromJson(Map<String, dynamic> json) {
    return PostComment(
      id: json['id'] ?? 0,
      content: json['content'] ?? '',
      author: json['author'] ?? json['username'] ?? 'Ẩn danh',
      parentId: json['parentId'] ?? json['parent_id'],
      createdAt: _parseDateTime(json['createdAt'] ?? json['created_at']),
      replies: json['replies'] != null
          ? (json['replies'] as List)
              .map((e) => PostComment.fromJson(e))
              .toList()
          : [],
    );
  }
}

// ==================== HELPER FUNCTIONS ====================

/// Format currency với dấu phẩy phân cách
String _formatCurrency(double value) {
  return '${value.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')} đ';
}

/// Parse DateTime an toàn
DateTime _parseDateTime(dynamic value) {
  if (value == null) return DateTime.now();
  if (value is DateTime) return value;
  return DateTime.tryParse(value.toString()) ?? DateTime.now();
}

/// Format date thành string dd/MM/yyyy
String formatDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}

/// Format date thành string dd/MM/yyyy HH:mm
String formatDateTime(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}

/// Format date ngắn dd/MM/yy
String formatDateShort(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year.toString().substring(2)}';
}
