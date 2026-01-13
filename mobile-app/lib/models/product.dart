import '../utils/constants.dart';
import 'dart:convert';


class Product {
  final int id;
  final String name;
  final String description;
  final double price;
  final double? discountPrice;
  final String? image;
  final List<String> images;
  final String? categoryName;
  final int? categoryId;
  final List<String> sizes;
  final List<String> colors;
  final int stock;
  final double? rating;
  final int? reviewCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? model3d;
  final bool isWishlisted;
  final bool isOnSale;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    this.discountPrice,
    this.image,
    this.images = const [],
    this.categoryName,
    this.categoryId,
    this.sizes = const [],
    this.colors = const [],
    required this.stock,
    this.rating,
    this.reviewCount,
    this.createdAt,
    this.updatedAt,
    this.model3d,
    this.isWishlisted = false,
    this.isOnSale = false,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    // 1. Parse ảnh và dùng ApiConstants.getImageUrl
    List<String> imagesList = _parseImages(json);

    final price = _parseDouble(json['price']);
    final discountPrice = json['discount_price'] != null &&
            _parseDouble(json['discount_price']) > 0
        ? _parseDouble(json['discount_price'])
        : null;
    final isOnSale = discountPrice != null && discountPrice < price;

    // Parse 3D model (Sửa link 3D luôn)
    String? model3dUrl;
    if (json['model3d'] != null || json['model_3d'] != null) {
      model3dUrl = ApiConstants.getImageUrl(
          (json['model3d'] ?? json['model_3d']).toString());
    }

    // Chọn ảnh đại diện
    String? mainImage = imagesList.isNotEmpty ? imagesList.first : null;

    return Product(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      price: price,
      discountPrice: discountPrice,
      image: mainImage,
      images: imagesList,
      categoryName: json['categoryName'] ?? json['category_name'],
      categoryId: json['categoryId'] ?? json['category_id'],
      sizes: _parseStringArray(json['sizes']),
      colors: _parseStringArray(json['colors']),
      stock: json['stock'] ?? 0,
      rating: _parseDouble(json['rating']),
      reviewCount: json['reviewCount'] ?? json['review_count'] ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'])
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'])
          : null,
      model3d: model3dUrl,
      isWishlisted: json['isWishlisted'] ?? json['is_wishlisted'] ?? false,
      isOnSale: isOnSale,
    );
  }

  // Parse images from backend response
  static List<String> _parseImages(Map<String, dynamic> json) {
    List<String> rawPaths = [];

    final dynamic imagesData = json['images'];
    final dynamic imageData = json['image'];

    // 1. Xử lý trường 'images'
    if (imagesData != null) {
      if (imagesData is List) {
        rawPaths.addAll(imagesData
            .map((img) => img.toString())
            .where((img) => img.isNotEmpty));
      } else if (imagesData is String && imagesData.isNotEmpty) {
        try {
          final decoded = jsonDecode(imagesData);
          if (decoded is List) {
            rawPaths.addAll(decoded
                .map((img) => img.toString())
                .where((img) => img.isNotEmpty));
          } else {
            rawPaths.addAll(imagesData.split(',').map((e) => e.trim()));
          }
        } catch (_) {
          rawPaths.addAll(imagesData.split(',').map((e) => e.trim()));
        }
      }
    }

    // 2. Fallback sang trường 'image'
    if (rawPaths.isEmpty &&
        imageData != null &&
        imageData.toString().isNotEmpty) {
      rawPaths.add(imageData.toString());
    }

    // 3. Sử dụng ApiConstants.getImageUrl để chuẩn hóa URL (Fix lỗi 10.0.2.2)
    List<String> finalUrls =
        rawPaths.map((path) => ApiConstants.getImageUrl(path)).toList();

    if (finalUrls.isEmpty) {
      finalUrls = [AppImages.placeholderProduct];
    }

    return finalUrls;
  }

  static List<String> _parseStringArray(dynamic value) {
    if (value == null) return [];
    if (value is List) return value.map((e) => e.toString()).toList();
    if (value is String) {
      final cleanValue = value.trim();
      if (cleanValue.startsWith('[') && cleanValue.endsWith(']')) {
        try {
          final List<dynamic> parsed = jsonDecode(cleanValue);
          return parsed.map((e) => e.toString().trim()).toList();
        } catch (_) {
          return cleanValue
              .substring(1, cleanValue.length - 1)
              .split(',')
              .map((e) => e.trim().replaceAll(RegExp(r'[\[\]\"]'), ''))
              .where((e) => e.isNotEmpty)
              .toList();
        }
      } else {
        return cleanValue.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
      }
    }
    return [];
  }

  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  // Getters
  double get displayPrice => discountPrice ?? price;
  bool get isInStock => stock > 0;
  bool get hasMultipleImages => images.length > 1;
  
  String get displayImage {
    if (images.isNotEmpty) return images.first;
    return AppImages.placeholderProduct;
  }

  String get formattedPrice {
    final displayValue = discountPrice ?? price;
    return '${displayValue.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (match) => '${match[1]},')} VNĐ';
  }

  String get stockStatus {
    if (stock == 0) return 'Hết hàng';
    if (stock <= 5) return 'Còn ít hàng';
    return 'Còn hàng';
  }

  // CopyWith giữ nguyên
  Product copyWith({
    int? id,
    String? name,
    String? description,
    double? price,
    double? discountPrice,
    String? image,
    List<String>? images,
    String? categoryName,
    int? categoryId,
    List<String>? sizes,
    List<String>? colors,
    int? stock,
    double? rating,
    int? reviewCount,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? model3d,
    bool? isWishlisted,
    bool? isOnSale,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      discountPrice: discountPrice ?? this.discountPrice,
      image: image ?? this.image,
      images: images ?? this.images,
      categoryName: categoryName ?? this.categoryName,
      categoryId: categoryId ?? this.categoryId,
      sizes: sizes ?? this.sizes,
      colors: colors ?? this.colors,
      stock: stock ?? this.stock,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      model3d: model3d ?? this.model3d,
      isWishlisted: isWishlisted ?? this.isWishlisted,
      isOnSale: isOnSale ?? this.isOnSale,
    );
  }
}

extension ProductListExtensions on List<Product> {
  List<Product> sortByPrice({bool ascending = true}) {
    final sorted = [...this];
    sorted.sort((a, b) => ascending
        ? a.displayPrice.compareTo(b.displayPrice)
        : b.displayPrice.compareTo(a.displayPrice));
    return sorted;
  }

  List<Product> filterByCategory(String? categoryName) {
    if (categoryName == null || categoryName.isEmpty) return this;
    return where((product) =>
            product.categoryName?.toLowerCase() == categoryName.toLowerCase())
        .toList();
  }

  List<Product> searchByName(String query) {
    if (query.isEmpty) return this;
    final lowerCaseQuery = query.toLowerCase();
    return where((product) =>
        product.name.toLowerCase().contains(lowerCaseQuery) ||
        product.description.toLowerCase().contains(lowerCaseQuery)).toList();
  }

  List<Product> filterInStock() {
    return where((product) => product.isInStock).toList();
  }
}