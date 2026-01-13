import '../utils/constants.dart';

class CartItem {
  final int productId;
  final String name;
  final double price;
  final String? image;
  final String size;
  final String color;
  int quantity;
  final List<String>? sizes;
  final List<String>? colors;
  final List<String>? variants;

  CartItem({
    required this.productId,
    required this.name,
    required this.price,
    this.image,
    required this.size,
    required this.color,
    required this.quantity,
    this.sizes,
    this.colors,
    this.variants,
  });

  factory CartItem.fromJson(Map<String, dynamic> json) {
    // SỬA: Dùng ApiConstants.getImageUrl
    String? imageUrl;
    if (json['image'] != null) {
      imageUrl = ApiConstants.getImageUrl(json['image'].toString());
    }

    return CartItem(
      productId: json['productId'] ?? json['id'] ?? 0,
      name: json['name'] ?? '',
      price: _parsePrice(json['price']),
      image: imageUrl, // Đã sửa link ảnh
      size: _parseSize(json['size']),
      color: _parseColor(json['color']),
      quantity: json['quantity'] ?? 1,
      sizes: _parseStringArray(json['sizes']),
      colors: _parseStringArray(json['colors']),
      variants: _parseStringArray(json['variants']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'name': name,
      'price': price,
      'image': image,
      'size': size,
      'color': color,
      'quantity': quantity,
      'sizes': sizes,
      'colors': colors,
      'variants': variants,
    };
  }

  CartItem copyWith({
    int? productId,
    String? name,
    double? price,
    String? image,
    String? size,
    String? color,
    int? quantity,
    List<String>? sizes,
    List<String>? colors,
    List<String>? variants,
  }) {
    return CartItem(
      productId: productId ?? this.productId,
      name: name ?? this.name,
      price: price ?? this.price,
      image: image ?? this.image,
      size: size ?? this.size,
      color: color ?? this.color,
      quantity: quantity ?? this.quantity,
      sizes: sizes ?? this.sizes,
      colors: colors ?? this.colors,
      variants: variants ?? this.variants,
    );
  }

  // Helper getters
  double get totalPrice => price * quantity;
  String get formattedPrice => _formatPrice(price);
  String get formattedTotalPrice => _formatPrice(totalPrice);
  String get cartKey => '${productId}_${size}_$color';
  bool get hasOptions => size.isNotEmpty || color.isNotEmpty;

  // Helper methods
  static double _parsePrice(dynamic price) {
    if (price == null) return 0.0;
    if (price is num) return price.toDouble();
    if (price is String) return double.tryParse(price) ?? 0.0;
    return 0.0;
  }

  static String _parseSize(dynamic size) {
    if (size == null) return '';
    if (size is List && size.isNotEmpty) return size.first.toString();
    if (size is String) {
      if (size.startsWith('[') && size.endsWith(']')) {
        try {
          final List<dynamic> sizeList = size
              .substring(1, size.length - 1)
              .split(',')
              .map((s) => s.trim().replaceAll('"', ''))
              .where((s) => s.isNotEmpty)
              .toList();
          return sizeList.isNotEmpty ? sizeList.first.toString() : '';
        } catch (e) {
          return size;
        }
      }
      return size;
    }
    return size.toString();
  }

  static String _parseColor(dynamic color) {
    if (color == null) return '';
    if (color is List && color.isNotEmpty) return color.first.toString();
    if (color is String) {
      if (color.startsWith('[') && color.endsWith(']')) {
        try {
          final List<dynamic> colorList = color
              .substring(1, color.length - 1)
              .split(',')
              .map((c) => c.trim().replaceAll('"', ''))
              .where((c) => c.isNotEmpty)
              .toList();
          return colorList.isNotEmpty ? colorList.first.toString() : '';
        } catch (e) {
          return color;
        }
      }
      return color;
    }
    return color.toString();
  }

  static List<String>? _parseStringArray(dynamic value) {
    if (value == null) return null;
    if (value is List) return value.map((e) => e.toString()).toList();
    if (value is String && value.isNotEmpty) {
      try {
        if (value.startsWith('[') && value.endsWith(']')) {
          final List<dynamic> list = value
              .substring(1, value.length - 1)
              .split(',')
              .map((e) => e.trim().replaceAll('"', ''))
              .where((e) => e.isNotEmpty)
              .toList();
          return list.map((e) => e.toString()).toList();
        } else {
          return value.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
        }
      } catch (e) {
        return [value];
      }
    }
    return null;
  }

  static String _formatPrice(double price) {
    return '${price.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
        )} VNĐ';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CartItem &&
          runtimeType == other.runtimeType &&
          productId == other.productId &&
          size == other.size &&
          color == other.color;

  @override
  int get hashCode => productId.hashCode ^ size.hashCode ^ color.hashCode;

  @override
  String toString() {
    return 'CartItem{productId: $productId, name: $name, price: $price, size: $size, color: $color, quantity: $quantity}';
  }
}