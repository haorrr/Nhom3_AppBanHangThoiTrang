import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import '../models/product.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';
import '../widgets/image_gallery_widget.dart';
import '../widgets/product_options_widget.dart';
import '../widgets/review_widget.dart';
import '../widgets/related_products_widget.dart';
import '../screens/virtual_try_on_screen.dart';


class ProductDetailScreen extends StatefulWidget {
  final int productId;
  final Product? product;

  const ProductDetailScreen({
    super.key,
    required this.productId,
    this.product,
  });

  @override
  // SỬA: Dùng TickerProviderStateMixin
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen>
    with TickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  late TabController _tabController;

  int _desiredTabCount = 3;

  Product? _product;
  List<Map<String, dynamic>> _reviews = [];
  List<Product> _relatedProducts = [];

  bool _isLoading = true;
  bool _isInWishlist = false;
  bool _isAddingToCart = false;

  String _selectedSize = '';
  String _selectedColor = '';
  int _selectedQuantity = 1;
  int _currentImageIndex = 0;

  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _desiredTabCount, vsync: this);
    _product = widget.product;
    _initializeData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _initializeData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await Future.wait([
        _loadProductDetails(),
        _loadReviews(),
        _loadRelatedProducts(),
        _checkWishlistStatus(),
      ]);

      // Cập nhật TabController sau khi đã tải _product
      if (_product != null &&
          _product!.model3d != null &&
          _product!.model3d!.isNotEmpty) {
        _updateTabControllerLength(4); // 4 tab: Có 3D View
        debugPrint('[3D Model] Product has 3D model: ${_product!.model3d}');
      } else {
        _updateTabControllerLength(3); // 3 tab: Không có 3D View
        debugPrint('[3D Model] Product does not have 3D model');
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Có lỗi xảy ra khi tải dữ liệu: $e';
      });
      debugPrint('Error initializing product detail: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _updateTabControllerLength(int newLength) {
    if (_desiredTabCount != newLength) {
      _desiredTabCount = newLength;

      final newController = TabController(
        length: newLength,
        vsync: this,
        initialIndex: _tabController.index.clamp(0, newLength - 1),
      );

      _tabController.dispose();
      _tabController = newController;

      if (mounted) setState(() {});
    }
  }

  Future<void> _loadProductDetails() async {
    if (_product != null) return;

    try {
      final response = await _apiService.get('/products/${widget.productId}');

      setState(() {
        _product = Product.fromJson(response);
        if (_product!.sizes.isNotEmpty) {
          _selectedSize = _product!.sizes.first;
        }
        if (_product!.colors.isNotEmpty) {
          _selectedColor = _product!.colors.first;
        }
      });

      // Debug log để kiểm tra model3d
      debugPrint('[ProductDetail] Loaded product: ${_product!.name}');
      debugPrint('[ProductDetail] model3d value: ${_product!.model3d}');
    } catch (e) {
      throw Exception('Không thể tải thông tin sản phẩm: $e');
    }
  }

  Future<void> _loadReviews() async {
    try {
      final response =
          await _apiService.get('/reviews/product/${widget.productId}');
      final reviewsData = response['reviews'] as List? ?? [];

      setState(() {
        _reviews = reviewsData
            .map((review) => {
                  'id': review['id'],
                  'userId': review['userId'],
                  'userName':
                      review['userName'] ?? review['username'] ?? 'Khách hàng',
                  'rating': review['rating']?.toDouble() ?? 0.0,
                  'comment': review['comment'] ?? '',
                  'createdAt': review['createdAt'],
                  'verified': review['verified'] ?? false,
                })
            .toList();
      });
    } catch (e) {
      debugPrint('Error loading reviews: $e');
      setState(() {
        _reviews = [];
      });
    }
  }

  Future<void> _loadRelatedProducts() async {
    try {
      if (_product?.categoryId == null) return;

      final response = await _apiService.get(
          '/products/search?categoryId=${_product!.categoryId}&limit=6&exclude=${widget.productId}');
      final productsData = response['products'] as List? ?? [];

      setState(() {
        _relatedProducts = productsData
            .map((json) => Product.fromJson(json as Map<String, dynamic>))
            .toList();
      });
    } catch (e) {
      debugPrint('Error loading related products: $e');
      setState(() {
        _relatedProducts = [];
      });
    }
  }

  Future<void> _checkWishlistStatus() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (!authProvider.isAuthenticated) return;

      final response =
          await _apiService.get('/wishlist/check/${widget.productId}');
      setState(() {
        _isInWishlist = response['isInWishlist'] ?? false;
      });
    } catch (e) {
      debugPrint('Error checking wishlist status: $e');
    }
  }

  /// Hàm xây dựng URL đầy đủ cho model 3D
  String _build3DModelUrl(String model3dPath) {
    debugPrint('[3D Model] Building URL for: $model3dPath');

    // Nếu đã là URL đầy đủ
    if (model3dPath.startsWith('http://') ||
        model3dPath.startsWith('https://')) {
      debugPrint('[3D Model] Already full URL: $model3dPath');
      return model3dPath;
    }

    // Xử lý path tương đối
    String cleanPath = model3dPath;

    // Loại bỏ dấu / ở đầu nếu có
    if (cleanPath.startsWith('/')) {
      cleanPath = cleanPath.substring(1);
    }

    // Kiểm tra nếu path đã chứa 'uploads/3d' hoặc 'Uploads/3d'
    if (cleanPath.toLowerCase().contains('uploads/3d')) {
      final fullUrl = '${ApiConstants.baseUrl}/$cleanPath';
      debugPrint('[3D Model] Path contains uploads/3d, full URL: $fullUrl');
      return fullUrl;
    }

    // Nếu chỉ là tên file, thêm đường dẫn đầy đủ
    final fullUrl = '${ApiConstants.baseUrl}/uploads/3d/$cleanPath';
    debugPrint('[3D Model] Built full URL: $fullUrl');
    return fullUrl;
  }

  /// Kiểm tra định dạng file 3D có hợp lệ không
  bool _isValidModel3DFormat(String url) {
    final lowerUrl = url.toLowerCase();
    return lowerUrl.endsWith('.glb') ||
        lowerUrl.endsWith('.gltf') ||
        lowerUrl.contains('.glb') ||
        lowerUrl.contains('.gltf');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: AppColors.backgroundGray,
      body: _isLoading
          ? _buildLoadingState()
          : _errorMessage != null
              ? _buildErrorState()
              : _buildContent(),
      bottomNavigationBar:
          _product?.isInStock == true ? _buildBottomBar() : null,
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: AppColors.primary),
          SizedBox(height: AppSpacing.md),
          Text(
            'Đang tải thông tin sản phẩm...',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 64,
              color: AppColors.error,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            ElevatedButton(
              onPressed: _initializeData,
              child: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_product == null) return const SizedBox();

    return CustomScrollView(
      slivers: [
        _buildAppBar(),
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildImageGallery(),
              _buildProductInfo(),
              _buildOptionsSection(),
              _buildTabSection(),
              _buildBottomPadding(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      pinned: true,
      expandedHeight: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Text(
        _product?.name ?? '',
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        overflow: TextOverflow.ellipsis,
      ),
      actions: [
        IconButton(
          icon: Icon(
            _isInWishlist ? Icons.favorite : Icons.favorite_border,
            color: _isInWishlist ? Colors.red : Colors.white,
          ),
          onPressed: _toggleWishlist,
        ),
        IconButton(
          icon: const Icon(Icons.share),
          onPressed: _shareProduct,
        ),
      ],
    );
  }

  Widget _buildImageGallery() {
    return Container(
      color: Colors.white,
      child: ImageGalleryWidget(
        images: _product!.images,
        currentIndex: _currentImageIndex,
        onPageChanged: (index) {
          setState(() {
            _currentImageIndex = index;
          });
        },
      ),
    );
  }

  Widget _buildProductInfo() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _product!.name,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          // Category
          if (_product!.categoryName != null)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _product!.categoryName!,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

          const SizedBox(height: AppSpacing.md),

          // Rating and reviews
          if (_product!.rating != null)
            Row(
              children: [
                Row(
                  children: List.generate(5, (index) {
                    return Icon(
                      Icons.star,
                      size: 16,
                      color: index < (_product!.rating! / 1).floor()
                          ? Colors.amber
                          : Colors.grey[300],
                    );
                  }),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  '${_product!.rating!.toStringAsFixed(1)} (${_reviews.length} đánh giá)',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),

          const SizedBox(height: AppSpacing.lg),

          // Price
          Row(
            children: [
              Text(
                _product!.formattedPrice,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              if (!_product!.isInStock)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'Hết hàng',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: AppSpacing.lg),

          // Badge 3D nếu có model 3D
          if (_product!.model3d != null && _product!.model3d!.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.view_in_ar, color: Colors.white, size: 16),
                  SizedBox(width: 4),
                  Text(
                    'Xem 3D',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

         

          // Stock status
          if (_product!.isInStock)
            Row(
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  color: AppColors.success,
                  size: 16,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Còn ${_product!.stock} sản phẩm',
                  style: const TextStyle(
                    color: AppColors.success,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildOptionsSection() {
    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      child: ProductOptionsWidget(
        sizes: _product!.sizes,
        colors: _product!.colors,
        selectedSize: _selectedSize,
        selectedColor: _selectedColor,
        selectedQuantity: _selectedQuantity,
        maxQuantity: _product!.stock,
        onSizeChanged: (size) {
          setState(() {
            _selectedSize = size;
          });
        },
        onColorChanged: (color) {
          setState(() {
            _selectedColor = color;
          });
        },
        onQuantityChanged: (quantity) {
          setState(() {
            _selectedQuantity = quantity;
          });
        },
      ),
    );
  }

  Widget _buildTabSection() {
    final int tabCount = _tabController.length;
    final bool has3DModel = tabCount == 4;

    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(
        
        children: [
          TabBar(
            controller: _tabController,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            isScrollable: has3DModel, // Cho phép scroll nếu có nhiều tab
            tabs: [
              const Tab(text: 'Mô tả'),
              const Tab(text: 'Đánh giá'),
              const Tab(text: 'Liên quan'),
              if (has3DModel)
                const Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.view_in_ar, size: 16),
                      SizedBox(width: 4),
                      Text('3D'),
                    ],
                  ),
                ),
            ],
          ),
          SizedBox(
            // SỬA: Dùng chiều cao linh hoạt để giảm lỗi RenderFlex overflow
            height: MediaQuery.of(context).size.height * 0.5,
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildDescriptionTab(),
                _buildReviewsTab(),
                _buildRelatedProductsTab(),
                if (has3DModel) _build3dModelTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDescriptionTab() {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Thông tin sản phẩm',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              _product!.description.isNotEmpty
                  ? _product!.description
                  : 'Chưa có mô tả chi tiết cho sản phẩm này.',
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.6,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Product specifications
            _buildSpecifications(),
          ],
        ),
      ),
    );
  }

  Widget _buildSpecifications() {
    final specs = [
      {
        'label': 'Mã sản phẩm',
        'value': 'SP${_product!.id.toString().padLeft(6, '0')}'
      },
      {
        'label': 'Danh mục',
        'value': _product!.categoryName ?? 'Chưa phân loại'
      },
      {
        'label': 'Kích thước có sẵn',
        'value':
            _product!.sizes.isNotEmpty ? _product!.sizes.join(', ') : 'Không có'
      },
      {
        'label': 'Màu sắc có sẵn',
        'value': _product!.colors.isNotEmpty
            ? _product!.colors.join(', ')
            : 'Không có'
      },
      {
        'label': 'Tình trạng kho',
        'value': _product!.isInStock ? 'Còn hàng' : 'Hết hàng'
      },
      // Thêm thông tin 3D model
      if (_product!.model3d != null && _product!.model3d!.isNotEmpty)
        {'label': 'Mô hình 3D', 'value': 'Có sẵn ✓'},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Thông số kỹ thuật',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ...specs.map((spec) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 120,
                    child: Text(
                      '${spec['label']}:',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      spec['value'] ?? '',
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            )),
      ],
    );
  }

  Widget _buildReviewsTab() {
    return ReviewWidget(
      reviews: _reviews,
      productId: _product!.id,
      onReviewAdded: () {
        _loadReviews();
        _loadProductDetails(); // Reload to update rating
      },
    );
  }

  Widget _buildRelatedProductsTab() {
    return RelatedProductsWidget(
      products: _relatedProducts,
      onProductTap: (product) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => ProductDetailScreen(
              productId: product.id,
              product: product,
            ),
          ),
        );
      },
    );
  }

  /// Widget để hiển thị mô hình 3D - CẬP NHẬT
  Widget _build3dModelTab() {
    // Kiểm tra null
    if (_product?.model3d == null || _product!.model3d!.isEmpty) {
      return _build3DModelPlaceholder('Không có mô hình 3D cho sản phẩm này.');
    }

    // Xây dựng URL đầy đủ
    final modelUrl = _build3DModelUrl(_product!.model3d!);
    debugPrint('[3D Model] Final model URL: $modelUrl');

    // Kiểm tra định dạng file
    if (!_isValidModel3DFormat(modelUrl)) {
      return _build3DModelPlaceholder(
        'Định dạng file 3D không được hỗ trợ.\nVui lòng sử dụng file .glb hoặc .gltf',
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        children: [
          // Header với hướng dẫn
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              children: [
                Icon(Icons.touch_app, color: AppColors.primary, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Kéo để xoay • Chụm để zoom • Nhấn AR để xem thực tế',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 3D Model Viewer
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Stack(
                  children: [
                    // ModelViewer widget
                    ModelViewer(
                      src: modelUrl,
                      alt: "Mô hình 3D của ${_product!.name}",

                      // AR Settings
                      ar: true,
                      arModes: const ['webxr', 'scene-viewer', 'quick-look'],
                      arScale: ArScale.auto,

                      // Camera & Controls
                      cameraControls: true,
                      autoRotate: true,
                      autoRotateDelay: 1000,
                      rotationPerSecond: '30deg',

                      // Interaction
                      interactionPrompt: InteractionPrompt.auto,
                      interactionPromptStyle: InteractionPromptStyle.basic,
                      interactionPromptThreshold: 3000,

                      // Visual Settings
                      backgroundColor: const Color(0xFFF5F5F5),
                      shadowIntensity: 1,
                      shadowSoftness: 1,
                      exposure: 1.0,

                      // Animation
                      autoPlay: true,
                      animationName: null, // Auto-detect animation

                      // Camera positioning
                      cameraTarget: '0m 0m 0m',
                      cameraOrbit: '0deg 75deg 105%',
                      minCameraOrbit: 'auto auto 5%',
                      maxCameraOrbit: 'auto auto 200%',
                      minFieldOfView: '10deg',
                      maxFieldOfView: '90deg',

                      // Touch
                      touchAction: TouchAction.panY,

                      // Loading
                      loading: Loading.eager,
                      reveal: Reveal.auto,

                      // Poster (ảnh hiển thị khi đang load)
                      poster: _product!.images.isNotEmpty
                          ? ApiConstants.getImageUrl(_product!.images.first)
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Placeholder khi không có hoặc lỗi 3D model
  Widget _build3DModelPlaceholder(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.view_in_ar_outlined,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomPadding() {
    return const SizedBox(height: 100); // Space for bottom buttons
  }

  Future<void> _toggleWishlist() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (!authProvider.isAuthenticated) {
        _showLoginRequired();
        return;
      }

      if (_isInWishlist) {
        await _apiService.delete('/wishlist/${_product!.id}');
        setState(() {
          _isInWishlist = false;
        });
        _showSnackBar('Đã xóa khỏi danh sách yêu thích', AppColors.info);
      } else {
        await _apiService.post('/wishlist', {'productId': _product!.id});
        setState(() {
          _isInWishlist = true;
        });
        _showSnackBar('Đã thêm vào danh sách yêu thích', AppColors.success);
      }
    } catch (e) {
      _showSnackBar('Có lỗi xảy ra: $e', AppColors.error);
    }
  }

  Future<void> _addToCart() async {
    if (!_validateSelection()) return;

    setState(() {
      _isAddingToCart = true;
    });

    try {
      final cartProvider = Provider.of<CartProvider>(context, listen: false);
      final success = await cartProvider.addToCart(
        _product!,
        _selectedQuantity,
        options: {'size': _selectedSize, 'color': _selectedColor},
      );

      if (success && mounted) {
        _showSnackBar('Đã thêm vào giỏ hàng', AppColors.success);
      }
    } catch (e) {
      _showSnackBar('Có lỗi xảy ra: $e', AppColors.error);
    } finally {
      setState(() {
        _isAddingToCart = false;
      });
    }
  }

  bool _validateSelection() {
    if (_product!.sizes.isNotEmpty && _selectedSize.isEmpty) {
      _showSnackBar('Vui lòng chọn kích thước', AppColors.error);
      return false;
    }
    if (_product!.colors.isNotEmpty && _selectedColor.isEmpty) {
      _showSnackBar('Vui lòng chọn màu sắc', AppColors.error);
      return false;
    }
    if (_selectedQuantity < 1) {
      _showSnackBar('Vui lòng chọn số lượng hợp lệ', AppColors.error);
      return false;
    }
    if (_selectedQuantity > _product!.stock) {
      _showSnackBar('Số lượng vượt quá tồn kho', AppColors.error);
      return false;
    }
    return true;
  }

  void _showLoginRequired() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Đăng nhập required'),
        content: const Text('Vui lòng đăng nhập để thực hiện chức năng này.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              // Navigate to login screen
            },
            child: const Text('Đăng nhập'),
          ),
        ],
      ),
    );
  }

  void _shareProduct() {
    // Share functionality
    _showSnackBar('Tính năng chia sẻ đang được phát triển', AppColors.info);
  }

  void _showSnackBar(String message, Color backgroundColor) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: backgroundColor,
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.md,
        bottom: MediaQuery.of(context).padding.bottom + AppSpacing.md,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 8,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  // Navigate to cart
                  Navigator.of(context).pushNamed('/cart');
                },
                icon: const Icon(Icons.shopping_cart_outlined),
                label: const Text('Giỏ hàng'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                onPressed: _product?.isInStock == true && !_isAddingToCart
                    ? _addToCart
                    : null,
                icon: _isAddingToCart
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.add_shopping_cart),
                label: Text(_isAddingToCart
                    ? 'Đang thêm...'
                    : _product?.isInStock == true
                        ? 'Thêm vào giỏ'
                        : 'Hết hàng'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _product?.isInStock == true
                      ? AppColors.primary
                      : Colors.grey,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            // Nút Thử Đồ
            IconButton(
              icon: const Icon(Icons.accessibility_new, color: Color(0xFFD4AF37)),
              style: IconButton.styleFrom(
                side: const BorderSide(color: Color(0xFFD4AF37)),
                padding: const EdgeInsets.all(12),
              ),
              tooltip: "Thử đồ Online",
              onPressed: () {
                if (widget.product != null) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => VirtualTryOnScreen(product: widget.product!),
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Đang tải dữ liệu sản phẩm..."))
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
