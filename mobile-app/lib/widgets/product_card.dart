import 'package:flutter/material.dart';
import '../models/product.dart';
import '../utils/constants.dart';

class ProductCard extends StatefulWidget {
  final Product product;
  final VoidCallback? onTap;
  final VoidCallback? onAddToCart;
  final bool showAddToCartButton;

  const ProductCard({
    super.key,
    required this.product,
    this.onTap,
    this.onAddToCart,
    this.showAddToCartButton = true,
  });

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  String? _currentImageUrl;
  int _imageRetryCount = 0;
  static const int _maxRetries = 3;

  @override
  void initState() {
    super.initState();
    _currentImageUrl = widget.product.displayImage;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product image với advanced error handling
              Expanded(
                flex: 3,
                child: Stack(
                  children: [
                    Container(
                      width: double.infinity,
                      height: double.infinity,
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(12),
                          topRight: Radius.circular(12),
                        ),
                        color: AppColors.backgroundGray,
                      ),
                      child: ClipRRect(
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(12),
                          topRight: Radius.circular(12),
                        ),
                        child: _buildProductImage(),
                      ),
                    ),

                    // Stock status badge
                    if (!widget.product.isInStock)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'Hết hàng',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),

                    // Wishlist icon
                    if (widget.product.isWishlisted)
                      const Positioned(
                        top: 6,
                        left: 6,
                        child: Icon(
                          Icons.favorite,
                          color: AppColors.error,
                          size: 16,
                        ),
                      ),
                  ],
                ),
              ),

              // Product details
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Product name
                      Flexible(
                        flex: 3,
                        child: Text(
                          widget.product.name,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                            height: 1.2,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),

                      const SizedBox(height: 2),

                      // Category
                      if (widget.product.categoryName != null)
                        Flexible(
                          flex: 1,
                          child: Text(
                            widget.product.categoryName!,
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),

                      const Spacer(),

                      // Rating and Price row
                      SizedBox(
                        height: 16,
                        child: Row(
                          children: [
                            // Rating
                            if (widget.product.rating != null)
                              Expanded(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.star,
                                      color: Colors.amber,
                                      size: 10,
                                    ),
                                    const SizedBox(width: 1),
                                    Text(
                                      widget.product.rating!.toStringAsFixed(1),
                                      style: const TextStyle(
                                        fontSize: 9,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            // Price
                            Expanded(
                              child: Text(
                                widget.product.formattedPrice,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                                textAlign: TextAlign.right,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 4),

                      // Add to cart button
                      if (widget.showAddToCartButton &&
                          widget.product.isInStock)
                        SizedBox(
                          width: double.infinity,
                          height: 24,
                          child: ElevatedButton(
                            onPressed: widget.onAddToCart,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                              elevation: 0,
                              minimumSize: const Size(0, 24),
                            ),
                            child: const Text(
                              'Thêm vào giỏ',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProductImage() {
    if (_currentImageUrl == null || _currentImageUrl!.isEmpty) {
      return _buildImagePlaceholder();
    }

    return Image.network(
      _currentImageUrl!,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;

        return Container(
          color: AppColors.backgroundGray,
          child: Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                color: AppColors.primary,
                strokeWidth: 2,
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded /
                        loadingProgress.expectedTotalBytes!
                    : null,
              ),
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) {
        debugPrint('Error loading image: $_currentImageUrl - Error: $error');

        // Try alternative image URLs
        return _handleImageError();
      },
    );
  }

  Widget _handleImageError() {
    // Try alternative image sources
    if (_imageRetryCount < _maxRetries) {
      _imageRetryCount++;

      // Get alternative image URLs
      final List<String> alternativeUrls = _getAlternativeImageUrls();

      if (_imageRetryCount <= alternativeUrls.length) {
        debugPrint(
          'Trying alternative image $_imageRetryCount: ${alternativeUrls[_imageRetryCount - 1]}',
        );

        // Update current image URL and rebuild
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            setState(() {
              _currentImageUrl = alternativeUrls[_imageRetryCount - 1];
            });
          }
        });

        // Return loading placeholder while switching
        return Container(
          color: AppColors.backgroundGray,
          child: const Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                color: AppColors.primary,
                strokeWidth: 2,
              ),
            ),
          ),
        );
      }
    }

    // All alternatives failed, show placeholder
    return _buildImagePlaceholder();
  }

  List<String> _getAlternativeImageUrls() {
    final List<String> alternatives = [];

    // Try all images from product.images list
    for (String img in widget.product.images) {
      if (img != _currentImageUrl && img.isNotEmpty) {
        alternatives.add(img);
      }
    }

    // Try different formats of the same image
    if (_currentImageUrl != null && _currentImageUrl!.isNotEmpty) {
      final originalUrl = _currentImageUrl!;

      // Extract filename without extension
      final uri = Uri.tryParse(originalUrl);
      if (uri != null && uri.pathSegments.isNotEmpty) {
        final filename = uri.pathSegments.last;
        final baseName = filename.contains('.')
            ? filename.substring(0, filename.lastIndexOf('.'))
            : filename;

        // Try common image formats
        const baseUrl = 'http://localhost:5000/uploads';
        for (String ext in ['jpg', 'jpeg', 'png', 'gif']) {
          final altUrl = '$baseUrl/$baseName.$ext';
          if (!alternatives.contains(altUrl)) {
            alternatives.add(altUrl);
          }
        }
      }
    }

    // Add fallback placeholder from Unsplash
    alternatives.add(_getPlaceholderImageUrl());

    return alternatives;
  }

  String _getPlaceholderImageUrl() {
    // Use Unsplash as fallback with relevant categories
    final category = widget.product.categoryName?.toLowerCase() ?? 'fashion';

    switch (category) {
      case 'áo':
      case 'shirt':
        return 'https://images.unsplash.com/photo-1571945153237-4929e783af4a?w=400&h=400&fit=crop&auto=format';
      case 'quần':
      case 'pants':
        return 'https://images.unsplash.com/photo-1594633312681-425c7b97ccd1?w=400&h=400&fit=crop&auto=format';
      case 'phụ kiện':
      case 'accessories':
        return 'https://images.unsplash.com/photo-1553062407-98eeb64c6a62?w=400&h=400&fit=crop&auto=format';
      case 'giày':
      case 'shoes':
        return 'https://images.unsplash.com/photo-1549298916-b41d501d3772?w=400&h=400&fit=crop&auto=format';
      default:
        return 'https://images.unsplash.com/photo-1441986300917-64674bd600d8?w=400&h=400&fit=crop&auto=format';
    }
  }

  Widget _buildImagePlaceholder() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: AppColors.backgroundGray,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.image_outlined,
            color: AppColors.textSecondary.withValues(alpha: 0.6),
            size: 24,
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              widget.product.name.isNotEmpty ? widget.product.name : 'Sản phẩm',
              style: TextStyle(
                color: AppColors.textSecondary.withValues(alpha: 0.6),
                fontSize: 8,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// Enhanced ProductGrid with better error handling
class ProductGrid extends StatelessWidget {
  final List<Product> products;
  final Function(Product)? onProductTap;
  final Function(Product)? onAddToCart;
  final bool showAddToCartButton;
  final int crossAxisCount;
  final double childAspectRatio;

  const ProductGrid({
    super.key,
    required this.products,
    this.onProductTap,
    this.onAddToCart,
    this.showAddToCartButton = true,
    this.crossAxisCount = 2,
    this.childAspectRatio = 0.8,
  });

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 64,
              color: AppColors.textSecondary,
            ),
            SizedBox(height: 16),
            Text(
              'Không có sản phẩm nào',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 16,
              ),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        childAspectRatio: childAspectRatio,
        crossAxisSpacing: AppSpacing.sm,
        mainAxisSpacing: AppSpacing.sm,
      ),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        return ProductCard(
          product: product,
          onTap: () => onProductTap?.call(product),
          onAddToCart: () => onAddToCart?.call(product),
          showAddToCartButton: showAddToCartButton && product.isInStock,
        );
      },
    );
  }
}
