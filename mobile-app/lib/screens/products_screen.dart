import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/product.dart';
import '../widgets/product_card.dart';
import '../providers/cart_provider.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';
import 'product_detail_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<Product> _products = [];
  List<Map<String, dynamic>> _categories = [];
  List<String> _availableColors = [];
  List<String> _availableSizes = [];

  bool _isLoading = false;
  Timer? _searchTimer;
  String? _errorMessage;
  int _currentPage = 1;
  final int _productsPerPage = 12;
  bool _hasMorePages = true;

  // Filter variables
  String _selectedCategory = '';
  String _selectedSort = 'newest';
  String _selectedColor = '';
  String _selectedSize = '';
  double _minPrice = 0;
  double _maxPrice = 50000000;
  double _minRating = 0;
  bool _onSale = false;

  final List<Map<String, String>> _sortOptions = [
    {'value': 'newest', 'label': 'Mới nhất'},
    {'value': 'price_asc', 'label': 'Giá thấp đến cao'},
    {'value': 'price_desc', 'label': 'Giá cao đến thấp'},
    {'value': 'rating_desc', 'label': 'Đánh giá cao nhất'},
  ];

  @override
  void initState() {
    super.initState();
    _initializeData();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMoreProducts();
    }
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

      if (mounted) {
        setState(() {
          _categories = categoriesData
              .map<Map<String, dynamic>>((cat) => {
                    'id': cat['id'],
                    'name': cat['name'],
                  })
              .toList();
        });
      }
    } catch (e) {
      debugPrint('Error loading categories: $e');
    }
  }

  Future<void> _loadProducts({bool append = false}) async {
    if (!append) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
        _currentPage = 1;
      });
    }

    try {
      final params = {
        'page': _currentPage.toString(),
        'limit': _productsPerPage.toString(),
        'sort': _selectedSort,
      };

      if (_searchController.text.isNotEmpty) {
        params['q'] = _searchController.text;
      }

      if (_selectedCategory.isNotEmpty) {
        final category = _categories.firstWhere(
          (cat) => cat['name'] == _selectedCategory,
          orElse: () => {'id': null},
        );
        if (category['id'] != null) {
          params['categoryId'] = category['id'].toString();
        }
      }

      if (_selectedColor.isNotEmpty) params['color'] = _selectedColor;
      if (_selectedSize.isNotEmpty) params['size'] = _selectedSize;
      if (_minPrice > 0) params['minPrice'] = _minPrice.toString();
      if (_maxPrice < 50000000) params['maxPrice'] = _maxPrice.toString();
      if (_minRating > 0) params['minRating'] = _minRating.toString();
      if (_onSale) params['onSale'] = 'true';

      final queryString = params.entries
          .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
          .join('&');

      final response = await _apiService.get('/products/search?$queryString');
      final productsData = response['products'] as List? ?? [];
      final total = response['total'] ?? productsData.length;

      final products = productsData
          .map((json) => Product.fromJson(json as Map<String, dynamic>))
          .toList();

      if (mounted) {
        setState(() {
          if (append) {
            _products.addAll(products);
          } else {
            _products = products;
          }
          _hasMorePages = _products.length < total;
          _isLoading = false;
          _extractAvailableOptions(append ? _products : products);
        });
      }
    } catch (e) {
      debugPrint('Error loading products: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Có lỗi xảy ra khi tải sản phẩm';
        });
      }
    }
  }

  void _extractAvailableOptions(List<Product> products) {
    final colors = <String>{};
    final sizes = <String>{};

    for (final product in products) {
      colors.addAll(product.colors);
      sizes.addAll(product.sizes);
    }

    setState(() {
      _availableColors = colors.toList()..sort();
      _availableSizes = sizes.toList()..sort();
    });
  }

  void _onSearch(String query) {
    _searchTimer?.cancel();
    _searchTimer = Timer(const Duration(milliseconds: 800), () {
      if (query == _searchController.text && mounted) {
        _loadProducts();
      }
    });
  }

  void _loadMoreProducts() {
    if (!_isLoading && _hasMorePages) {
      setState(() {
        _currentPage++;
      });
      _loadProducts(append: true);
    }
  }

  void _clearFilters() {
    setState(() {
      _selectedCategory = '';
      _selectedColor = '';
      _selectedSize = '';
      _minPrice = 0;
      _maxPrice = 50000000;
      _minRating = 0;
      _onSale = false;
      _selectedSort = 'newest';
    });
    _loadProducts();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundGray,
      body: CustomScrollView(
        controller: _scrollController,
        slivers: [
          // SliverAppBar thay cho AppBar thông thường
          SliverAppBar(
            expandedHeight: 60,
            floating: true,
            pinned: true,
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            automaticallyImplyLeading: false,
            leading: IconButton(
              icon: const Icon(Icons.menu),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
            title: const Text('Sản phẩm'),
            actions: [
              IconButton(
                icon: const Icon(Icons.filter_list),
                onPressed: () => _showFilterBottomSheet(),
              ),
            ],
          ),

          // Search bar and sort
          SliverToBoxAdapter(
            child: Container(
              color: AppColors.primary,
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.backgroundGray,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                ),
                child: Column(
                  children: [
                    const SizedBox(height: AppSpacing.md),
                    _buildSearchAndSort(),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ),
              ),
            ),
          ),

          // Filter chips
          if (_hasActiveFilters())
            SliverToBoxAdapter(
              child: _buildActiveFiltersChips(),
            ),

          // Products grid
          _buildProductsGrid(),

          // Loading indicator
          if (_isLoading && _products.isNotEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              ),
            ),

          // Padding for BottomNavBar
          const SliverToBoxAdapter(
            child: SizedBox(height: 100),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndSort() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                decoration: const InputDecoration(
                  hintText: 'Tìm kiếm sản phẩm...',
                  prefixIcon:
                      Icon(Icons.search, color: AppColors.textSecondary),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                ),
                onChanged: _onSearch,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: DropdownButton<String>(
              value: _selectedSort,
              icon: const Icon(Icons.sort, color: AppColors.textSecondary),
              underline: const SizedBox(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedSort = value;
                  });
                  _loadProducts();
                }
              },
              items: _sortOptions
                  .map(
                    (option) => DropdownMenuItem<String>(
                      value: option['value'],
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          option['label']!,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  bool _hasActiveFilters() {
    return _selectedCategory.isNotEmpty ||
        _selectedColor.isNotEmpty ||
        _selectedSize.isNotEmpty ||
        _minPrice > 0 ||
        _maxPrice < 50000000 ||
        _minRating > 0 ||
        _onSale;
  }

  Widget _buildActiveFiltersChips() {
    final activeFilters = <Widget>[];

    if (_selectedCategory.isNotEmpty) {
      activeFilters.add(_buildFilterChip(_selectedCategory, () {
        setState(() => _selectedCategory = '');
        _loadProducts();
      }));
    }

    if (_selectedColor.isNotEmpty) {
      activeFilters.add(_buildFilterChip(_selectedColor, () {
        setState(() => _selectedColor = '');
        _loadProducts();
      }));
    }

    if (_selectedSize.isNotEmpty) {
      activeFilters.add(_buildFilterChip(_selectedSize, () {
        setState(() => _selectedSize = '');
        _loadProducts();
      }));
    }

    if (_onSale) {
      activeFilters.add(_buildFilterChip('Đang giảm giá', () {
        setState(() => _onSale = false);
        _loadProducts();
      }));
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: 8,
              children: activeFilters,
            ),
          ),
          TextButton(
            onPressed: _clearFilters,
            child: const Text('Xóa tất cả'),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, VoidCallback onDelete) {
    return Chip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      deleteIcon: const Icon(Icons.close, size: 16),
      onDeleted: onDelete,
      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
      deleteIconColor: AppColors.primary,
    );
  }

  Widget _buildProductsGrid() {
    if (_isLoading && _products.isEmpty) {
      return const SliverFillRemaining(
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    if (_errorMessage != null && _products.isEmpty) {
      return SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: AppColors.error),
              const SizedBox(height: AppSpacing.md),
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.md),
              ElevatedButton(
                onPressed: _loadProducts,
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }

    if (_products.isEmpty) {
      return const SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.inventory_2_outlined,
                  size: 64, color: AppColors.textSecondary),
              SizedBox(height: AppSpacing.md),
              Text(
                'Không tìm thấy sản phẩm nào',
                style: TextStyle(
                  fontSize: 16,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.all(AppSpacing.md),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.6,
          crossAxisSpacing: AppSpacing.md,
          mainAxisSpacing: AppSpacing.md,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final product = _products[index];
            return ProductCard(
              product: product,
              onTap: () => _navigateToProductDetail(product),
              onAddToCart: () => _addToCart(product),
            );
          },
          childCount: _products.length,
        ),
      ),
    );
  }

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _buildFilterSheet(),
    );
  }

  Widget _buildFilterSheet() {
    return StatefulBuilder(
      builder: (context, setState) => Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Bộ lọc',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _selectedCategory = '';
                      _selectedColor = '';
                      _selectedSize = '';
                      _minPrice = 0;
                      _maxPrice = 50000000;
                      _minRating = 0;
                      _onSale = false;
                    });
                  },
                  child: const Text('Xóa bộ lọc'),
                ),
              ],
            ),
            const Divider(),
            Expanded(
              child: ListView(
                children: [
                  _buildFilterSection(
                    title: 'Danh mục',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _categories.map((cat) {
                        final isSelected = _selectedCategory == cat['name'];
                        return FilterChip(
                          label: Text(cat['name']),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              _selectedCategory = selected ? cat['name'] : '';
                            });
                          },
                          selectedColor: AppColors.primary,
                          checkmarkColor: Colors.white,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : AppColors.textPrimary,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  if (_availableColors.isNotEmpty)
                    _buildFilterSection(
                      title: 'Màu sắc',
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _availableColors.map((color) {
                          final isSelected = _selectedColor == color;
                          return FilterChip(
                            label: Text(color),
                            selected: isSelected,
                            onSelected: (selected) {
                              setState(() {
                                _selectedColor = selected ? color : '';
                              });
                            },
                            selectedColor: AppColors.primary,
                            checkmarkColor: Colors.white,
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  if (_availableSizes.isNotEmpty)
                    _buildFilterSection(
                      title: 'Kích thước',
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _availableSizes.map((size) {
                          final isSelected = _selectedSize == size;
                          return FilterChip(
                            label: Text(size),
                            selected: isSelected,
                            onSelected: (selected) {
                              setState(() {
                                _selectedSize = selected ? size : '';
                              });
                            },
                            selectedColor: AppColors.primary,
                            checkmarkColor: Colors.white,
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  _buildFilterSection(
                    title: 'Khoảng giá',
                    child: Column(
                      children: [
                        RangeSlider(
                          values: RangeValues(_minPrice, _maxPrice),
                          min: 0,
                          max: 50000000,
                          divisions: 100,
                          activeColor: AppColors.primary,
                          labels: RangeLabels(
                            '${(_minPrice / 1000000).toStringAsFixed(1)}M',
                            '${(_maxPrice / 1000000).toStringAsFixed(1)}M',
                          ),
                          onChanged: (values) {
                            setState(() {
                              _minPrice = values.start;
                              _maxPrice = values.end;
                            });
                          },
                        ),
                        Text(
                            '${(_minPrice / 1000).toStringAsFixed(0)}K - ${(_maxPrice / 1000).toStringAsFixed(0)}K VNĐ'),
                      ],
                    ),
                  ),
                  _buildFilterSection(
                    title: 'Đánh giá tối thiểu',
                    child: Column(
                      children: [
                        Slider(
                          value: _minRating,
                          min: 0,
                          max: 5,
                          divisions: 10,
                          activeColor: AppColors.primary,
                          label: _minRating.toStringAsFixed(1),
                          onChanged: (value) {
                            setState(() {
                              _minRating = value;
                            });
                          },
                        ),
                        Text('${_minRating.toStringAsFixed(1)} sao trở lên'),
                      ],
                    ),
                  ),
                  _buildFilterSection(
                    title: 'Khuyến mãi',
                    child: SwitchListTile(
                      title: const Text('Đang giảm giá'),
                      value: _onSale,
                      onChanged: (value) {
                        setState(() {
                          _onSale = value;
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _loadProducts();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: Text('Áp dụng (${_products.length} sản phẩm)'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterSection({required String title, required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          child,
        ],
      ),
    );
  }

  void _navigateToProductDetail(Product product) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ProductDetailScreen(
          productId: product.id,
          product: product,
        ),
      ),
    );
  }

  Future<void> _addToCart(Product product) async {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);

    if (product.sizes.isNotEmpty || product.colors.isNotEmpty) {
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
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } else {
      final success = await cartProvider.addToCart(product, 1);
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đã thêm "${product.name}" vào giỏ hàng'),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<Map<String, String>?> _showProductOptionsDialog(
      Product product) async {
    if (product.sizes.isEmpty && product.colors.isEmpty) {
      return {'size': 'M', 'color': 'Đen'};
    }

    return showDialog<Map<String, String>>(
      context: context,
      builder: (context) {
        String selectedSize =
            product.sizes.isNotEmpty ? product.sizes.first : '';
        String selectedColor =
            product.colors.isNotEmpty ? product.colors.first : '';

        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text('Chọn tùy chọn cho ${product.name}'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (product.sizes.isNotEmpty) ...[
                      const Text('Kích thước:',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        children: product.sizes
                            .map(
                              (size) => ChoiceChip(
                                label: Text(size),
                                selected: selectedSize == size,
                                onSelected: (selected) {
                                  if (selected) {
                                    setState(() => selectedSize = size);
                                  }
                                },
                                selectedColor: AppColors.primary,
                                labelStyle: TextStyle(
                                  color: selectedSize == size
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    if (product.colors.isNotEmpty) ...[
                      const Text('Màu sắc:',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        children: product.colors
                            .map(
                              (color) => ChoiceChip(
                                label: Text(color),
                                selected: selectedColor == color,
                                onSelected: (selected) {
                                  if (selected) {
                                    setState(() => selectedColor = color);
                                  }
                                },
                                selectedColor: AppColors.primary,
                                labelStyle: TextStyle(
                                  color: selectedColor == color
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Hủy'),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (product.sizes.isNotEmpty && selectedSize.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Vui lòng chọn kích thước'),
                            backgroundColor: AppColors.error),
                      );
                      return;
                    }
                    if (product.colors.isNotEmpty && selectedColor.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Vui lòng chọn màu sắc'),
                            backgroundColor: AppColors.error),
                      );
                      return;
                    }
                    Navigator.of(context).pop({
                      'size': selectedSize,
                      'color': selectedColor,
                    });
                  },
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
