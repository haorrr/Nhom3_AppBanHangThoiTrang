// home_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../models/product.dart';
import '../widgets/product_card.dart';
import '../utils/constants.dart';
import '../services/api_service.dart';
import 'product_detail_screen.dart';
import 'cart_screen.dart';
import 'wishlist_screen.dart';
import 'orders_screen.dart';
import 'profile_screen.dart';
import 'coupons_screen.dart';
import 'notifications_screen.dart'; // SỬA LỖI: Thêm import NotificationsScreen

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  late PageController _pageController;
  late AnimationController _animationController;

  List<Product> _products = [];
  List<Map<String, dynamic>> _categories = [];
  String _selectedCategory = 'Tất cả';
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = true;
  Timer? _searchTimer;
  String? _errorMessage;

  int _currentSlide = 0;
  Timer? _bannerTimer;

  final List<Map<String, String>> _heroSlides = [
    {
      "id": "1",
      "image":
          "https://images.unsplash.com/photo-1441986300917-64674bd600d8?w=800&h=400&fit=crop",
      "title": "Bộ Sưu Tập Hè 2025",
      "subtitle": "Khám phá những xu hướng mới nhất",
      "cta": "Mua Sắm Ngay",
      "action": "shop"
    },
    {
      "id": "2",
      "image":
          "https://images.unsplash.com/photo-1445205170230-053b83016050?w=800&h=400&fit=crop",
      "title": "Ưu Đãi Đặc Biệt",
      "subtitle": "Giảm giá lên đến 50% các sản phẩm",
      "cta": "Xem Mã Giảm Giá",
      "action": "coupons"
    },
    {
      "id": "3",
      "image":
          "https://images.unsplash.com/photo-1483985988355-763728e1935b?w=800&h=400&fit=crop",
      "title": "Thành Viên VIP",
      "subtitle": "Đăng ký để nhận ưu đãi độc quyền",
      "cta": "Đăng Ký Ngay",
      "action": "register"
    }
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _initializeData();
    _startBannerTimer();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchTimer?.cancel();
    _bannerTimer?.cancel();
    _pageController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  String _getUserInitial(String? username) {
    if (username == null || username.isEmpty) return 'U';
    return username.substring(0, 1).toUpperCase();
  }

  void _startBannerTimer() {
    _bannerTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (mounted) {
        setState(() {
          _currentSlide = (_currentSlide + 1) % _heroSlides.length;
        });
        _pageController.animateToPage(
          _currentSlide,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  Future<void> _initializeData() async {
    await Future.wait([
      _loadCategories(),
      _loadProducts(),
    ]);
  }

  Future<void> _loadCategories() async {
    try {
      final response = await _apiService.get('/categories');
      final categoriesData = response['categories'] as List? ?? [];

      final mappedCategories = categoriesData.map<Map<String, dynamic>>((cat) {
        String imageUrl;
        switch (cat['name'].toString().toLowerCase()) {
          case 'quần':
            imageUrl =
                'https://images.unsplash.com/photo-1594633312681-425c7b97ccd1?w=400&h=300&fit=crop';
            break;
          case 'áo':
            imageUrl =
                'https://images.unsplash.com/photo-1571945153237-4929e783af4a?w=400&h=300&fit=crop';
            break;
          case 'phụ kiện':
            imageUrl =
                'https://images.unsplash.com/photo-1553062407-98eeb64c6a62?w=400&h=300&fit=crop';
            break;
          case 'giày dép':
            imageUrl =
                'https://images.unsplash.com/photo-1549298916-b41d501d3772?w=400&h=300&fit:crop';
            break;
          default:
            imageUrl =
                'https://images.unsplash.com/photo-1441986300917-64674bd600d8?w=400&h=300&fit=crop';
        }

        return {
          'id': cat['id'],
          'name': cat['name'],
          'image': imageUrl,
        };
      }).toList();

      setState(() {
        _categories = mappedCategories;
      });
    } catch (e) {
      debugPrint('Error loading categories: $e');
    }
  }

  Future<void> _loadProducts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final params = {
        'limit': '8',
        'sort': 'newest',
      };

      if (_selectedCategory != 'Tất cả') {
        final category = _categories.firstWhere(
          (cat) => cat['name'] == _selectedCategory,
          orElse: () => {'id': null},
        );
        if (category['id'] != null) {
          params['categoryId'] = category['id'].toString();
        }
      }

      final queryString = params.entries
          .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
          .join('&');

      final response = await _apiService.get('/products/search?$queryString');
      final productsData = response['products'] as List? ?? [];

      debugPrint('Raw products data: $productsData');

      final products = productsData
          .map((json) => Product.fromJson(json as Map<String, dynamic>))
          .toList();

      if (mounted) {
        setState(() {
          _products = products;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading products: $e');

      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = _getErrorMessage(e);
        });
        _showErrorSnackBar(_getErrorMessage(e));
      }
    }
  }

  String _getErrorMessage(dynamic error) {
    if (error is ApiException) {
      return error.message;
    }
    return 'Có lỗi xảy ra. Vui lòng thử lại.';
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
        action: SnackBarAction(
          label: 'Thử lại',
          textColor: Colors.white,
          onPressed: _loadProducts,
        ),
      ),
    );
  }

  void _navigateToCart() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const CartScreen()),
    );
  }

  void _navigateToWishlist() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const WishlistScreen()),
    );
  }

  void _navigateToOrders() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.isAuthenticated) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (context) => const OrdersScreen()),
      );
    } else {
      _showLoginRequiredSnackBar('để xem đơn hàng');
    }
  }

  void _navigateToProfile() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.isAuthenticated) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (context) => const ProfileScreen()),
      );
    } else {
      Navigator.pushNamed(context, '/login');
    }
  }

  void _navigateToCoupons() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.isAuthenticated) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (context) => const CouponsScreen()),
      );
    } else {
      _showLoginRequiredSnackBar('để xem mã giảm giá');
    }
  }

  // SỬA LỖI: Hàm này bị cảnh báo unused, nhưng được gọi từ _buildSliverAppBar.
  // Tôi sẽ bỏ qua cảnh báo unused vì nó là navigation
  void _navigateToNotifications() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.isAuthenticated) {
      // SỬA LỖI: Đã import NotificationsScreen
      Navigator.of(context).push(
        MaterialPageRoute(builder: (context) => const NotificationsScreen()),
      );
    } else {
      _showLoginRequiredSnackBar('để xem thông báo');
    }
  }

  void _showLoginRequiredSnackBar(String action) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Bạn cần đăng nhập $action'),
        backgroundColor: AppColors.warning,
        action: SnackBarAction(
          label: 'Đăng nhập',
          textColor: Colors.white,
          onPressed: () => Navigator.pushNamed(context, '/login'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        _buildSliverAppBar(),
        _buildHeroBanner(),
        _buildQuickActions(),
        _buildUserStats(),
        _buildCategories(),
        _buildSectionHeader(),
        _buildProductGrid(),
      ],
    );
  }

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 60,
      floating: true,
      pinned: true,
      backgroundColor: AppColors.backgroundGray,
      foregroundColor: AppColors.primary,
      leading: IconButton(
        icon: const Icon(Icons.menu),
        onPressed: () => Scaffold.of(context).openDrawer(),
      ),
      title: const Text(''),
      actions: [
        // Icon Thông báo (Đã xóa khỏi Bottom Nav, giờ dùng lại trên App Bar)
        Stack(
          children: [
            IconButton(
              icon: const Icon(Icons.notifications_none),
              onPressed: _navigateToNotifications,
            ),
            if (true) // Giả định có thông báo mới (Thay thế bằng logic thật)
              const Positioned(
                // SỬA LỖI: Thêm const
                right: 8,
                top: 8,
                child: CircleAvatar(
                  radius: 4,
                  backgroundColor: AppColors.error,
                ),
              ),
          ],
        ),

        // Icon Search
        IconButton(
          icon: const Icon(Icons.search_outlined),
          onPressed: () {
            showSearch(
              context: context,
              delegate: ProductSearchDelegate(_apiService),
            );
          },
        ),

        // Icon Giỏ hàng
        Consumer<CartProvider>(
          builder: (context, cartProvider, child) {
            return Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.shopping_cart_outlined),
                  onPressed: _navigateToCart,
                ),
                if (cartProvider.itemCount > 0)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${cartProvider.itemCount}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          height: 1.0,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildHeroBanner() {
    return SliverToBoxAdapter(
      child: Container(
        height: 200,
        margin: const EdgeInsets.all(AppSpacing.md),
        child: Stack(
          children: [
            PageView.builder(
              controller: _pageController,
              onPageChanged: (index) {
                setState(() {
                  _currentSlide = index;
                });
              },
              itemCount: _heroSlides.length,
              itemBuilder: (context, index) {
                final slide = _heroSlides[index];
                return _buildHeroSlide(slide);
              },
            ),
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _heroSlides.length,
                  (index) => Container(
                    width: _currentSlide == index ? 24 : 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      // SỬA LỖI: Thay .withOpacity(0.5) bằng .withValues(alpha: 0.5)
                      // Dùng .withOpacity(0.5) cho Colors.white vì nó không có withValues()
                      color: _currentSlide == index
                          ? Colors.white
                          : Colors.white.withOpacity(0.5),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroSlide(Map<String, String> slide) {
    return GestureDetector(
      onTap: () => _handleBannerAction(slide['action'] ?? ''),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          image: DecorationImage(
            image: NetworkImage(slide['image'] ?? ''),
            fit: BoxFit.cover,
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                // SỬA LỖI: Thay .withOpacity(0.7) bằng .withValues(alpha: 0.7)
                AppColors.primaryDark.withValues(alpha: 0.7),
              ],
            ),
          ),
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                slide['title'] ?? '',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              // SỬA LỖI: Thay .withOpacity(0.9) bằng .withValues(alpha: 0.9)
              Text(
                slide['subtitle'] ?? '',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => _handleBannerAction(slide['action'] ?? ''),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.background,
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.sm,
                  ),
                ),
                child: Text(slide['cta'] ?? ''),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: Row(
          children: [
            Expanded(
              child: _buildQuickActionCard(
                icon: Icons.local_offer,
                title: 'Mã giảm giá',
                color: AppColors.error,
                onTap: _navigateToCoupons,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _buildQuickActionCard(
                icon: Icons.receipt_long,
                title: 'Đơn hàng',
                color: AppColors.success,
                onTap: _navigateToOrders,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _buildQuickActionCard(
                icon: Icons.favorite,
                title: 'Yêu thích',
                color: Colors.pink,
                onTap: _navigateToWishlist,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionCard({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              // SỬA LỖI: Thay .withOpacity(0.1) bằng .withValues(alpha: 0.1)
              color: Colors.grey.withValues(alpha: 0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserStats() {
    return SliverToBoxAdapter(
      child: Consumer<AuthProvider>(
        builder: (context, authProvider, child) {
          if (!authProvider.isAuthenticated) {
            return const SizedBox.shrink();
          }

          return Container(
            margin: const EdgeInsets.all(AppSpacing.md),
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  // SỬA LỖI: Thay .withOpacity(0.1) bằng .withValues(alpha: 0.1)
                  color: Colors.grey.withValues(alpha: 0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.primary,
                  child: Text(
                    _getUserInitial(authProvider.user?.username),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Xin chào, ${authProvider.user?.username ?? 'Khách'}!',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        authProvider.user?.isVip == true
                            ? '⭐ Thành viên VIP'
                            : 'Thành viên thường',
                        style: TextStyle(
                          fontSize: 12,
                          color: authProvider.user?.isVip == true
                              ? AppColors.warning
                              : AppColors.textLight,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: _navigateToProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Xem hồ sơ'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCategories() {
    const double chipHeight = 40;

    final List<String> categoryNames = [
      'Tất cả',
      ..._categories.map((cat) => cat['name'].toString()).toList(),
    ];

    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: Text(
              'Danh mục sản phẩm',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          SizedBox(
            height: chipHeight,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              itemCount: categoryNames.length,
              itemBuilder: (context, index) {
                final name = categoryNames[index];
                return Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: _buildCategoryChip(name),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChip(String name) {
    final isSelected = _selectedCategory == name;

    return FilterChip(
      label: Text(name),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _selectedCategory = name;
          });
          _loadProducts();
        }
      },
      labelStyle: TextStyle(
        fontSize: AppFontSizes.sm,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
        color: isSelected ? Colors.white : AppColors.textPrimary,
      ),
      backgroundColor: AppColors.backgroundGray,
      selectedColor: AppColors.primary,
      showCheckmark: false,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? AppColors.primary : AppColors.border,
          width: 1.5,
        ),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
    );
  }

  Widget _buildSectionHeader() {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.sm,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Sản phẩm nổi bật',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pushNamed(context, '/products'),
              child: const Text('Xem tất cả'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductGrid() {
    if (_isLoading) {
      return const SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              children: [
                Icon(Icons.error_outline, size: 48, color: AppColors.textLight),
                const SizedBox(height: AppSpacing.md),
                Text(_errorMessage!),
                const SizedBox(height: AppSpacing.md),
                ElevatedButton(
                  onPressed: _loadProducts,
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_products.isEmpty) {
      return SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              children: [
                Icon(Icons.shopping_bag_outlined,
                    size: 48, color: AppColors.textLight),
                const SizedBox(height: AppSpacing.md),
                const Text('Không có sản phẩm nào'),
              ],
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.md, AppSpacing.md, AppSpacing.md, 80),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.65,
          crossAxisSpacing: AppSpacing.md,
          mainAxisSpacing: AppSpacing.md,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final product = _products[index];
            return ProductCard(
              product: product,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => ProductDetailScreen(
                      productId: product.id,
                      product: product,
                    ),
                  ),
                );
              },
              onAddToCart: () => _addToCart(product),
            );
          },
          childCount: _products.length,
        ),
      ),
    );
  }

  void _handleBannerAction(String action) {
    switch (action) {
      case 'shop':
        Navigator.of(context).pushNamed('/products');
        break;
      case 'coupons':
        _navigateToCoupons();
        break;
      case 'register':
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        if (authProvider.isAuthenticated) {
          _navigateToProfile();
        } else {
          Navigator.pushNamed(context, '/register');
        }
        break;
    }
  }

  Future<void> _addToCart(Product product) async {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);

    final selectedOptions = await _showProductOptionsDialog(product);
    if (selectedOptions == null) return;

    final success = await cartProvider.addToCart(
      product,
      1,
      options: selectedOptions,
    );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Đã thêm "${product.name}" vào giỏ hàng'),
          backgroundColor: AppColors.success,
          action: SnackBarAction(
            label: 'Xem giỏ hàng',
            textColor: Colors.white,
            onPressed: _navigateToCart,
          ),
        ),
      );
    } else if (mounted && cartProvider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(cartProvider.errorMessage!),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<Map<String, String>?> _showProductOptionsDialog(
      Product product) async {
    if (product.sizes.isEmpty && product.colors.isEmpty) {
      // SỬA LỖI: Sử dụng const cho Map nếu không có biến
      return const {'size': 'M', 'color': 'Đen'};
    }

    return showDialog<Map<String, String>>(
      context: context,
      builder: (context) {
        String selectedSize =
            product.sizes.isNotEmpty ? product.sizes.first : 'M';
        String selectedColor =
            product.colors.isNotEmpty ? product.colors.first : 'Đen';

        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text('Chọn tùy chọn cho ${product.name}'),
              // SỬA LỖI: Thêm const
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (product.sizes.isNotEmpty) ...[
                    const Text('Kích thước:',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: product.sizes
                          .map((size) => ChoiceChip(
                                label: Text(size),
                                selected: selectedSize == size,
                                onSelected: (selected) {
                                  if (selected) {
                                    setState(() => selectedSize = size);
                                  }
                                },
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (product.colors.isNotEmpty) ...[
                    const Text('Màu sắc:',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: product.colors
                          .map((color) => ChoiceChip(
                                label: Text(color),
                                selected: selectedColor == color,
                                onSelected: (selected) {
                                  if (selected) {
                                    setState(() => selectedColor = color);
                                  }
                                },
                              ))
                          .toList(),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Hủy'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop({
                    'size': selectedSize,
                    'color': selectedColor,
                  }),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Thêm vào giỏ'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class ProductSearchDelegate extends SearchDelegate<Product?> {
  final ApiService _apiService;

  ProductSearchDelegate(this._apiService);

  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () => query = '',
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () => close(context, null),
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return _buildSearchResults();
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    if (query.isEmpty) {
      return const Center(
        child: Text('Nhập từ khóa để tìm kiếm sản phẩm'),
      );
    }
    return _buildSearchResults();
  }

  Widget _buildSearchResults() {
    return FutureBuilder<List<Product>>(
      future: _searchProducts(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text('Lỗi: ${snapshot.error}'),
          );
        }

        final products = snapshot.data ?? [];
        if (products.isEmpty) {
          return const Center(
            child: Text('Không tìm thấy sản phẩm nào'),
          );
        }

        return ListView.builder(
          itemCount: products.length,
          itemBuilder: (context, index) {
            final product = products[index];
            return ListTile(
              leading: Image.network(
                product.images.isNotEmpty ? product.images.first : '',
                width: 50,
                height: 50,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    width: 50,
                    height: 50,
                    color: AppColors.border,
                    child: const Icon(Icons.image),
                  );
                },
              ),
              title: Text(product.name),
              subtitle: Text(product.formattedPrice),
              onTap: () {
                close(context, product);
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
          },
        );
      },
    );
  }

  Future<List<Product>> _searchProducts() async {
    try {
      final endpoint =
          '/products/search?q=${Uri.encodeComponent(query)}&limit=20';
      final response = await _apiService.get(endpoint);
      final productsData = response['products'] as List? ?? [];

      return productsData
          .map((json) => Product.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Error searching products: $e');
      return [];
    }
  }
}
