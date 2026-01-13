// lib/screens/admin/manage_products_screen.dart
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../../providers/admin_provider.dart';
import '../../models/admin_models.dart';
import '../../models/category.dart' as models;
import '../../widgets/admin_layout.dart';
import '../../utils/constants.dart';

// Type alias
typedef AppCategory = models.Category;

/// Design System Colors - Products Screen
class ProductsDesign {
  static const Color primaryBlack = Color(0xFF0D0D0D);
  static const Color primaryDark = Color(0xFF1A1A1A);
  static const Color primaryGray = Color(0xFF2D2D2D);
  static const Color secondaryGray = Color(0xFF4A4A4A);
  static const Color mediumGray = Color(0xFF6B6B6B);
  static const Color lightGray = Color(0xFF9A9A9A);
  static const Color borderGray = Color(0xFFE5E5E5);
  static const Color backgroundLight = Color(0xFFF8F9FA);
  static const Color backgroundCard = Color(0xFFFFFFFF);

  static const Color accentSuccess = Color(0xFF22C55E);
  static const Color accentError = Color(0xFFEF4444);
  static const Color accentWarning = Color(0xFFF59E0B);
  static const Color accentInfo = Color(0xFF3B82F6);

  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF6B6B6B);
  static const Color textLight = Color(0xFF9A9A9A);
  static const Color textOnDark = Color(0xFFFFFFFF);

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04), // Used .withValues()
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];

  static List<BoxShadow> get modalShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.15), // Used .withValues()
          blurRadius: 40,
          offset: const Offset(0, 16),
        ),
      ];

  static const double radiusXs = 6.0;
  static const double radiusSm = 10.0;
  static const double radiusMd = 14.0;
  static const double radiusLg = 18.0;
  static const double radiusXl = 24.0;
  static const double radiusFull = 100.0;

  static const double spacingXs = 4.0;
  static const double spacingSm = 8.0;
  static const double spacingMd = 16.0;
  static const double spacingLg = 24.0;
  static const double spacingXl = 32.0;
}

/// ManageProductsScreen - Quản lý sản phẩm
class ManageProductsScreen extends StatefulWidget {
  const ManageProductsScreen({super.key});

  @override
  State<ManageProductsScreen> createState() => _ManageProductsScreenState();
}

class _ManageProductsScreenState extends State<ManageProductsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _viewMode = 'grid';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final adminProvider = Provider.of<AdminProvider>(context, listen: false);
    await Future.wait([
      adminProvider.fetchAllProducts(),
      adminProvider.fetchCategories(),
    ]);
  }

  Future<void> _refreshData() async {
    await _loadData();
  }

  void _showProductModal({AdminProduct? product}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.5), // Used .withValues()
      builder: (context) => _ProductFormModal(
        product: product,
        onSaved: () {
          Navigator.pop(context);
          _loadData();
        },
        onCancel: () => Navigator.pop(context),
      ),
    );
  }

  void _showDeleteConfirmation(AdminProduct product) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ProductsDesign.backgroundCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ProductsDesign.radiusLg),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: ProductsDesign.accentError
                    .withValues(alpha: 0.1), // Used .withValues()
                borderRadius: BorderRadius.circular(ProductsDesign.radiusSm),
              ),
              child: const Icon(
                Icons.warning_amber_rounded,
                color: ProductsDesign.accentError,
                size: 22,
              ),
            ),
            const SizedBox(width: ProductsDesign.spacingMd),
            const Text(
              'Xác nhận xóa',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(ProductsDesign.radiusSm),
              child: Image.network(
                product.thumbnail,
                width: 80,
                height: 80,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: ProductsDesign.borderGray,
                    borderRadius:
                        BorderRadius.circular(ProductsDesign.radiusSm),
                  ),
                  child: const Icon(Icons.image_not_supported_rounded),
                ),
              ),
            ),
            const SizedBox(height: ProductsDesign.spacingMd),
            Text(
              'Bạn có chắc muốn xóa "${product.name}"?',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: ProductsDesign.textSecondary,
                fontSize: 15,
              ),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.all(ProductsDesign.spacingMd),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              foregroundColor: ProductsDesign.textSecondary,
            ),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final adminProvider =
                  Provider.of<AdminProvider>(context, listen: false);
              // Wait for deletion to complete before checking context
              final success = await adminProvider.deleteProduct(product.id);

              if (!context.mounted) return; // Fixed: Added mounted check

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(success ? 'Đã xóa sản phẩm' : 'Không thể xóa'),
                  backgroundColor: success
                      ? ProductsDesign.accentSuccess
                      : ProductsDesign.accentError,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(ProductsDesign.radiusSm),
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: ProductsDesign.accentError,
              foregroundColor: ProductsDesign.textOnDark,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(ProductsDesign.radiusSm),
              ),
            ),
            child: const Text('Xóa',
                style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  void _showUpdateStockDialog(AdminProduct product) {
    final controller = TextEditingController(text: product.stock.toString());

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ProductsDesign.backgroundCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ProductsDesign.radiusLg),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: ProductsDesign.primaryBlack
                    .withValues(alpha: 0.05), // Used .withValues()
                borderRadius: BorderRadius.circular(ProductsDesign.radiusSm),
              ),
              child: const Icon(
                Icons.inventory_rounded,
                color: ProductsDesign.primaryBlack,
                size: 22,
              ),
            ),
            const SizedBox(width: ProductsDesign.spacingMd),
            const Text(
              'Cập nhật tồn kho',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              product.name,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: ProductsDesign.textPrimary,
              ),
            ),
            const SizedBox(height: ProductsDesign.spacingMd),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Số lượng tồn kho',
                labelStyle:
                    const TextStyle(color: ProductsDesign.textSecondary),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(ProductsDesign.radiusSm),
                  borderSide:
                      const BorderSide(color: ProductsDesign.borderGray),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(ProductsDesign.radiusSm),
                  borderSide: const BorderSide(
                      color: ProductsDesign.primaryBlack, width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: ProductsDesign.spacingMd,
                  vertical: ProductsDesign.spacingMd,
                ),
              ),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.all(ProductsDesign.spacingMd),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              foregroundColor: ProductsDesign.textSecondary,
            ),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              final stock = int.tryParse(controller.text) ?? 0;
              Navigator.pop(context);

              final adminProvider =
                  Provider.of<AdminProvider>(context, listen: false);
              final success =
                  await adminProvider.updateStock(product.id, stock);

              if (!context.mounted) return;

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content:
                      Text(success ? 'Đã cập nhật tồn kho' : 'Có lỗi xảy ra'),
                  backgroundColor: success
                      ? ProductsDesign.accentSuccess
                      : ProductsDesign.accentError,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(ProductsDesign.radiusSm),
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: ProductsDesign.primaryBlack,
              foregroundColor: ProductsDesign.textOnDark,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(ProductsDesign.radiusSm),
              ),
            ),
            child: const Text('Cập nhật',
                style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 768;

    return AdminLayout(
      title: 'Quản Lý Sản Phẩm',
      // Fixed: Loại bỏ các actions khỏi TopBar để tối ưu hóa không gian trên mobile
      actions: const [],
      child: Consumer<AdminProvider>(
        builder: (context, adminProvider, child) {
          return RefreshIndicator(
            onRefresh: _refreshData,
            color: ProductsDesign.primaryBlack,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(ProductsDesign.spacingLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- NEW: Nút Thêm Sản Phẩm được di chuyển xuống Body ---
                  _buildAddProductButton(isMobile),
                  const SizedBox(height: ProductsDesign.spacingLg),
                  // -----------------------------------------------------

                  // Fixed: Loại bỏ _buildStatsCards và khoảng cách thừa
                  // Stats Cards (Đã bị loại bỏ hoàn toàn)

                  // Filters & View Toggle
                  _buildFiltersAndViewToggle(adminProvider),
                  const SizedBox(height: ProductsDesign.spacingLg),

                  // Products List/Grid
                  _buildProductsView(adminProvider),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAddProductButton(bool isMobile) {
    return ElevatedButton.icon(
      onPressed: () => _showProductModal(),
      icon: const Icon(Icons.add_rounded, size: 20),
      label: Text(
        isMobile ? 'Thêm' : 'Thêm Sản Phẩm',
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: ProductsDesign.primaryBlack,
        foregroundColor: ProductsDesign.textOnDark,
        elevation: 0,
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 16 : 24, // Tăng nhẹ padding cho nút chính
          vertical: isMobile ? 12 : 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ProductsDesign.radiusSm),
        ),
      ),
    );
  }

  // Fixed: Xóa định nghĩa method này (unused_element)
  // Widget _buildStatsCards(AdminProvider adminProvider) {
  //   return const SizedBox.shrink();
  // }

  Widget _buildFiltersAndViewToggle(AdminProvider adminProvider) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 768;

    return Container(
      // Fixed: Thêm const ở đây (prefer_const_constructors)
      padding: const EdgeInsets.all(ProductsDesign.spacingMd),
      decoration: BoxDecoration(
        color: ProductsDesign.backgroundCard,
        // Fixed: Thêm const ở đây (prefer_const_literals_to_create_immutables)
        borderRadius:
            const BorderRadius.all(Radius.circular(ProductsDesign.radiusMd)),
        boxShadow: ProductsDesign.cardShadow,
        border: Border.all(
          color: ProductsDesign.borderGray
              .withValues(alpha: 0.5), // Used .withValues()
          width: 1,
        ),
      ),
      child: Column(
        // Sử dụng Column để Stack theo chiều dọc trên mobile
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search
          SizedBox(
            width: double.infinity, // Fixed: Full width trên mobile
            child: TextField(
              controller: _searchController,
              onChanged: adminProvider.setSearchQuery,
              decoration: InputDecoration(
                hintText: 'Tìm kiếm sản phẩm...',
                hintStyle: const TextStyle(color: ProductsDesign.lightGray),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: ProductsDesign.lightGray,
                ),
                filled: true,
                fillColor: ProductsDesign.backgroundLight,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(ProductsDesign.radiusSm),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(ProductsDesign.radiusSm),
                  borderSide: const BorderSide(
                    color: ProductsDesign.primaryBlack,
                    width: 2,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),

          if (isMobile)
            const SizedBox(
                height: ProductsDesign.spacingMd), // Khoảng cách trên mobile

          // Filters and View Toggle (Sử dụng Row để căn chỉnh)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Status filter
              Expanded(
                child: Container(
                  // Fixed: Thêm const ở đây (prefer_const_constructors)
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: ProductsDesign.backgroundLight,
                    borderRadius:
                        BorderRadius.circular(ProductsDesign.radiusSm),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true, // Fixed: Cho phép Dropdown mở rộng
                      value: adminProvider.filterStatus,
                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: ProductsDesign.primaryGray,
                      ),
                      style: const TextStyle(
                        color: ProductsDesign.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                      items: const [
                        DropdownMenuItem(value: 'all', child: Text('Tất cả')),
                        DropdownMenuItem(
                            value: 'in-stock', child: Text('Còn hàng')),
                        DropdownMenuItem(
                            value: 'low-stock', child: Text('Sắp hết')),
                        DropdownMenuItem(
                            value: 'out-of-stock', child: Text('Hết hàng')),
                      ],
                      onChanged: (value) =>
                          adminProvider.setFilterStatus(value ?? 'all'),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: ProductsDesign.spacingSm),

              // View toggle
              Container(
                decoration: BoxDecoration(
                  color: ProductsDesign.backgroundLight,
                  borderRadius: BorderRadius.circular(ProductsDesign.radiusSm),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ViewToggleButton(
                      icon: Icons.grid_view_rounded,
                      isSelected: _viewMode == 'grid',
                      onTap: () => setState(() => _viewMode = 'grid'),
                    ),
                    _ViewToggleButton(
                      icon: Icons.view_list_rounded,
                      isSelected: _viewMode == 'list',
                      onTap: () => setState(() => _viewMode = 'list'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProductsView(AdminProvider adminProvider) {
    if (adminProvider.isLoadingProducts) {
      return Center(
        child: Padding(
          // Fixed: Thêm const ở đây
          padding: const EdgeInsets.all(ProductsDesign.spacingXl * 2),
          child: Column(
            children: [
              const CircularProgressIndicator(
                color: ProductsDesign.primaryBlack,
                strokeWidth: 2,
              ),
              const SizedBox(height: ProductsDesign.spacingMd),
              const Text(
                // Added const
                'Đang tải sản phẩm...',
                style: TextStyle(
                  color: ProductsDesign.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final products = adminProvider.filteredProducts;

    if (products.isEmpty) {
      return Center(
        child: Padding(
          // Fixed: Thêm const ở đây
          padding: const EdgeInsets.all(ProductsDesign.spacingXl * 2),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: ProductsDesign.borderGray
                      .withValues(alpha: 0.3), // Used .withValues()
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.inventory_2_outlined,
                  size: 48,
                  color: ProductsDesign.lightGray,
                ),
              ),
              const SizedBox(height: ProductsDesign.spacingMd),
              const Text(
                'Không có sản phẩm nào',
                style: TextStyle(
                  color: ProductsDesign.textSecondary,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: ProductsDesign.spacingSm),
              const Text(
                // Added const
                'Thử thay đổi bộ lọc hoặc thêm sản phẩm mới',
                style: TextStyle(
                  color: ProductsDesign.lightGray,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_viewMode == 'grid') {
      return LayoutBuilder(
        builder: (context, constraints) {
          final crossAxisCount = constraints.maxWidth > 1200
              ? 4
              : constraints.maxWidth > 800
                  ? 3
                  : 2;

          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: ProductsDesign.spacingMd,
              crossAxisSpacing: ProductsDesign.spacingMd,
              childAspectRatio: 0.62,
            ),
            itemCount: products.length,
            itemBuilder: (context, index) {
              return _ProductGridCard(
                product: products[index],
                onTap: () => _showProductModal(product: products[index]),
                onEdit: () => _showProductModal(product: products[index]),
                onDelete: () => _showDeleteConfirmation(products[index]),
                onUpdateStock: () => _showUpdateStockDialog(products[index]),
              );
            },
          );
        },
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: products.length,
      separatorBuilder: (_, __) =>
          const SizedBox(height: ProductsDesign.spacingSm),
      itemBuilder: (context, index) {
        return _ProductListCard(
          product: products[index],
          onTap: () => _showProductModal(product: products[index]),
          onEdit: () => _showProductModal(product: products[index]),
          onDelete: () => _showDeleteConfirmation(products[index]),
          onUpdateStock: () => _showUpdateStockDialog(products[index]),
        );
      },
    );
  }
}

// ==================== VIEW TOGGLE BUTTON ====================
class _ViewToggleButton extends StatelessWidget {
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  // Fixed: Thêm const
  const _ViewToggleButton({
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(ProductsDesign.radiusSm),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isSelected ? ProductsDesign.primaryBlack : Colors.transparent,
          borderRadius: BorderRadius.circular(ProductsDesign.radiusSm),
        ),
        child: Icon(
          icon,
          color:
              isSelected ? ProductsDesign.textOnDark : ProductsDesign.lightGray,
          size: 20,
        ),
      ),
    );
  }
}

// ==================== PRODUCT GRID CARD ====================
class _ProductGridCard extends StatelessWidget {
  final AdminProduct product;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onUpdateStock;

  const _ProductGridCard({
    required this.product,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.onUpdateStock,
  });

  String _formatPrice(double price) {
    return '${price.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}đ';
  }

  Color _getStockColor() {
    if (product.stock <= 0) return ProductsDesign.accentError;
    if (product.stock <= 10) return ProductsDesign.accentWarning;
    return ProductsDesign.accentSuccess;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: ProductsDesign.backgroundCard,
        borderRadius: BorderRadius.circular(ProductsDesign.radiusMd),
        boxShadow: ProductsDesign.cardShadow,
        border: Border.all(
          color: ProductsDesign.borderGray
              .withValues(alpha: 0.5), // Used .withValues()
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(ProductsDesign.radiusMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            Expanded(
              flex: 3,
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(ProductsDesign.radiusMd),
                    ),
                    child: Image.network(
                      product.thumbnail,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: ProductsDesign.backgroundLight,
                        child: const Center(
                          child: Icon(
                            Icons.image_not_supported_rounded,
                            size: 40,
                            color: ProductsDesign.lightGray,
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Stock badge
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _getStockColor(),
                        borderRadius:
                            BorderRadius.circular(ProductsDesign.radiusFull),
                      ),
                      child: Text(
                        product.stockStatusLabel,
                        style: const TextStyle(
                          color: ProductsDesign.textOnDark,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Info
            Expanded(
              flex: 4,
              child: Padding(
                // Fixed: Thêm const
                padding: const EdgeInsets.all(ProductsDesign.spacingMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: ProductsDesign.textPrimary,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatPrice(product.effectivePrice),
                      style: const TextStyle(
                        color: ProductsDesign.primaryBlack,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        _ActionIconButton(
                          icon: Icons.inventory_rounded,
                          onTap: onUpdateStock,
                          tooltip: 'Cập nhật tồn kho',
                        ),
                        const SizedBox(width: 4),
                        _ActionIconButton(
                          icon: Icons.edit_rounded,
                          onTap: onEdit,
                          tooltip: 'Sửa',
                        ),
                        const SizedBox(width: 4),
                        _ActionIconButton(
                          icon: Icons.delete_rounded,
                          onTap: onDelete,
                          tooltip: 'Xóa',
                          isDestructive: true,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== PRODUCT LIST CARD ====================
class _ProductListCard extends StatelessWidget {
  final AdminProduct product;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onUpdateStock;

  const _ProductListCard({
    required this.product,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.onUpdateStock,
  });

  String _formatPrice(double price) {
    return '${price.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}đ';
  }

  Color _getStockColor() {
    if (product.stock <= 0) return ProductsDesign.accentError;
    if (product.stock <= 10) return ProductsDesign.accentWarning;
    return ProductsDesign.accentSuccess;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      // Fixed: Thêm const
      padding: const EdgeInsets.all(ProductsDesign.spacingMd),
      decoration: BoxDecoration(
        color: ProductsDesign.backgroundCard,
        // Fixed: Thêm const
        borderRadius:
            const BorderRadius.all(Radius.circular(ProductsDesign.radiusMd)),
        boxShadow: ProductsDesign.cardShadow,
        border: Border.all(
          color: ProductsDesign.borderGray
              .withValues(alpha: 0.5), // Used .withValues()
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(ProductsDesign.radiusMd),
        child: Row(
          children: [
            ClipRRect(
              // Fixed: Thêm const
              borderRadius: const BorderRadius.all(
                  Radius.circular(ProductsDesign.radiusSm)),
              child: Image.network(
                product.thumbnail,
                width: 64,
                height: 64,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: ProductsDesign.backgroundLight,
                    // Fixed: Thêm const
                    borderRadius: const BorderRadius.all(
                        Radius.circular(ProductsDesign.radiusSm)),
                  ),
                  child: const Icon(
                    Icons.image_not_supported_rounded,
                    color: ProductsDesign.lightGray,
                  ),
                ),
              ),
            ),
            const SizedBox(width: ProductsDesign.spacingMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: ProductsDesign.textPrimary,
                      fontSize: 15,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatPrice(product.effectivePrice),
                    style: const TextStyle(
                      color: ProductsDesign.primaryBlack,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: _getStockColor()
                          .withValues(alpha: 0.1), // Used .withValues()
                      borderRadius:
                          BorderRadius.circular(ProductsDesign.radiusXs),
                    ),
                    child: Text(
                      'Tồn kho: ${product.stock}',
                      style: TextStyle(
                        fontSize: 12,
                        color: _getStockColor(),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ActionIconButton(
                  icon: Icons.inventory_rounded,
                  onTap: onUpdateStock,
                  tooltip: 'Cập nhật tồn kho',
                ),
                _ActionIconButton(
                  icon: Icons.edit_rounded,
                  onTap: onEdit,
                  tooltip: 'Sửa',
                ),
                _ActionIconButton(
                  icon: Icons.delete_rounded,
                  onTap: onDelete,
                  tooltip: 'Xóa',
                  isDestructive: true,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== ACTION ICON BUTTON ====================
class _ActionIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final bool isDestructive;

  const _ActionIconButton({
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(ProductsDesign.radiusSm),
        child: Container(
          padding: const EdgeInsets.all(8),
          child: Icon(
            icon,
            size: 18,
            color: isDestructive
                ? ProductsDesign.accentError
                : ProductsDesign.lightGray,
          ),
        ),
      ),
    );
  }
}

// ==================== PENDING IMAGE MODEL ====================
class _PendingImage {
  final String name;
  final dynamic bytes; // Sử dụng dynamic để chứa Uint8List
  final String? path;

  const _PendingImage({required this.name, this.bytes, this.path});

  bool get canPreview => bytes != null || path != null;
}

// ==================== PRODUCT FORM MODAL ====================
class _ProductFormModal extends StatefulWidget {
  final AdminProduct? product;
  final VoidCallback onSaved;
  final VoidCallback onCancel;

  const _ProductFormModal({
    this.product,
    required this.onSaved,
    required this.onCancel,
  });

  @override
  State<_ProductFormModal> createState() => _ProductFormModalState();
}

class _ProductFormModalState extends State<_ProductFormModal> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _priceController;
  late TextEditingController _discountPriceController;
  late TextEditingController _stockController;
  late TextEditingController _descriptionController;

  int? _selectedCategoryId;
  List<String> _imageUrls = [];
  final List<_PendingImage> _pendingImages = [];
  List<String> _sizes = [];
  List<String> _colors = [];
  String? _model3dUrl;

  bool _isLoading = false;
  bool _isUploading = false;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final product = widget.product;

    _nameController = TextEditingController(text: product?.name ?? '');
    _priceController =
        TextEditingController(text: product?.price.toStringAsFixed(0) ?? '');
    _discountPriceController = TextEditingController(
        text: product?.discountPrice?.toStringAsFixed(0) ?? '');
    _stockController =
        TextEditingController(text: product?.stock.toString() ?? '0');
    _descriptionController =
        TextEditingController(text: product?.description ?? '');

    _selectedCategoryId = product?.categoryId;
    _imageUrls = List.from(product?.images ?? []);
    _sizes = List.from(product?.sizes ?? []);
    _colors = List.from(product?.colors ?? []);
    _model3dUrl = product?.model3d;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _discountPriceController.dispose();
    _stockController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ProductsDesign.radiusSm),
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    if (_imageUrls.length + _pendingImages.length >= 4) {
      _showSnackBar('Tối đa 4 hình ảnh', ProductsDesign.accentWarning);
      return;
    }

    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: true,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;

        final pendingImage = _PendingImage(
          name: file.name,
          bytes: file.bytes,
          path: kIsWeb ? null : file.path,
        );

        setState(() => _pendingImages.add(pendingImage));
        await _uploadImage(pendingImage);
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
      _showSnackBar('Lỗi khi chọn ảnh: $e', ProductsDesign.accentError);
    }
  }

  Future<void> _uploadImage(_PendingImage pendingImage) async {
    setState(() => _isUploading = true);

    try {
      final adminProvider = Provider.of<AdminProvider>(context, listen: false);
      String? imageUrl;

      if (kIsWeb) {
        if (pendingImage.bytes != null) {
          imageUrl = await adminProvider.uploadImageBytes(
            pendingImage.bytes!,
            pendingImage.name,
          );
        } else {
          throw Exception('Không có dữ liệu ảnh (Web)');
        }
      } else {
        if (pendingImage.path != null) {
          imageUrl = await adminProvider.uploadImage(pendingImage.path!);
        } else if (pendingImage.bytes != null) {
          imageUrl = await adminProvider.uploadImageBytes(
            pendingImage.bytes!,
            pendingImage.name,
          );
        } else {
          throw Exception('Không có dữ liệu ảnh (Mobile)');
        }
      }

      if (imageUrl != null && mounted) {
        setState(() {
          _imageUrls.add(imageUrl!);
          _pendingImages.remove(pendingImage);
        });
        _showSnackBar('Đã upload ảnh thành công', ProductsDesign.accentSuccess);
      } else {
        setState(() => _pendingImages.remove(pendingImage));
        _showSnackBar('Upload ảnh thất bại', ProductsDesign.accentError);
      }
    } catch (e) {
      debugPrint('Error uploading image: $e');
      setState(() => _pendingImages.remove(pendingImage));
      _showSnackBar('Lỗi upload: $e', ProductsDesign.accentError);
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  void _removeImage(int index) {
    setState(() => _imageUrls.removeAt(index));
  }

  void _showImageSourceBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: ProductsDesign.backgroundCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(ProductsDesign.radiusXl),
        ),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          // Fixed: Thêm const
          padding: const EdgeInsets.all(ProductsDesign.spacingLg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: ProductsDesign.borderGray,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: ProductsDesign.spacingLg),
              const Text(
                'Chọn nguồn ảnh',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: ProductsDesign.spacingLg),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _ImageSourceOption(
                    icon: Icons.photo_library_rounded,
                    label: kIsWeb ? 'Chọn file' : 'Thư viện',
                    onTap: () {
                      Navigator.pop(context);
                      _pickImage();
                    },
                  ),
                  _ImageSourceOption(
                    icon: Icons.link_rounded,
                    label: 'Nhập URL',
                    onTap: () {
                      Navigator.pop(context);
                      _showAddUrlDialog();
                    },
                  ),
                ],
              ),
              const SizedBox(height: ProductsDesign.spacingMd),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddUrlDialog() {
    if (_imageUrls.length >= 4) {
      _showSnackBar('Tối đa 4 hình ảnh', ProductsDesign.accentWarning);
      return;
    }

    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ProductsDesign.backgroundCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ProductsDesign.radiusLg),
        ),
        title: const Text(
          'Thêm URL hình ảnh',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 18,
            letterSpacing: -0.5,
          ),
        ),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: 'https://example.com/image.jpg',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(ProductsDesign.radiusSm),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(ProductsDesign.radiusSm),
              borderSide: const BorderSide(
                color: ProductsDesign.primaryBlack,
                width: 2,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                setState(() => _imageUrls.add(controller.text));
                Navigator.pop(context);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: ProductsDesign.primaryBlack,
              foregroundColor: ProductsDesign.textOnDark,
            ),
            child: const Text('Thêm'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAndUploadModel3d() async {
    if (_model3dUrl != null) {
      _showSnackBar('Mỗi sản phẩm chỉ được có 1 mô hình 3D',
          ProductsDesign.accentWarning);
      return;
    }

    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['glb', 'gltf', 'fbx'],
        allowMultiple: false,
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      if (file.bytes == null && file.path == null) {
        _showSnackBar(
            'Lỗi: Không có dữ liệu file.', ProductsDesign.accentError);
        return;
      }

      setState(() => _isUploading = true);
      _showSnackBar('Đang upload file 3D...', ProductsDesign.accentInfo);

      final adminProvider = Provider.of<AdminProvider>(context, listen: false);
      String? modelUrl;

      if (!kIsWeb && file.path != null) {
        modelUrl = await adminProvider.uploadModel3d(file.path!);
      } else if (file.bytes != null) {
        modelUrl = await adminProvider.uploadModel3dBytes(
          file.bytes!,
          file.name,
        );
      }

      if (!mounted) return;

      if (modelUrl != null) {
        setState(() {
          _model3dUrl = ApiConstants.getImageUrl(modelUrl!);
          _showSnackBar(
              'Đã upload Model 3D thành công', ProductsDesign.accentSuccess);
        });
      } else {
        _showSnackBar('Upload Model 3D thất bại', ProductsDesign.accentError);
      }
    } catch (e) {
      debugPrint('Error picking or uploading 3D model: $e');
      _showSnackBar('Lỗi khi xử lý file 3D: $e', ProductsDesign.accentError);
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  void _removeModel3d() {
    setState(() => _model3dUrl = null);
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategoryId == null) {
      _showSnackBar(
          'Vui lòng chọn Danh mục sản phẩm', ProductsDesign.accentError);
      return;
    }

    if (_imageUrls.isEmpty) {
      _showSnackBar(
          'Vui lòng thêm ít nhất 1 hình ảnh', ProductsDesign.accentError);
      return;
    }

    if (_pendingImages.isNotEmpty || _isUploading) {
      _showSnackBar(
          'Vui lòng đợi ảnh/file 3D upload xong', ProductsDesign.accentWarning);
      return;
    }

    setState(() => _isLoading = true);

    final priceText = _priceController.text.trim();
    final discountPriceText = _discountPriceController.text.trim();
    final stockText = _stockController.text.trim();

    final rawPrice = double.tryParse(priceText) ?? 0.0;
    final rawDiscountPrice = double.tryParse(discountPriceText) ?? 0.0;
    final rawStock = int.tryParse(stockText) ?? 0;

    final finalDiscountPrice =
        (rawDiscountPrice > 0 && rawDiscountPrice < rawPrice)
            ? rawDiscountPrice
            : null;

    final adminProvider = Provider.of<AdminProvider>(context, listen: false);

    final productData = {
      'name': _nameController.text.trim(),
      'price': rawPrice,
      'discount_price': finalDiscountPrice,
      'stock': rawStock,
      'categoryId': _selectedCategoryId,
      'description': _descriptionController.text.trim(),
      'images': _imageUrls,
      'sizes': _sizes,
      'colors': _colors,
      'model3d': _model3dUrl,
      'variants': [],
    };

    bool success;
    try {
      if (_isEditing) {
        success =
            await adminProvider.updateProduct(widget.product!.id, productData);
      } else {
        success = await adminProvider.createProduct(productData);
      }
    } catch (e) {
      success = false;
    }

    if (mounted) {
      setState(() => _isLoading = false);

      if (success) {
        _showSnackBar(
          _isEditing ? 'Đã cập nhật sản phẩm' : 'Đã thêm sản phẩm mới',
          ProductsDesign.accentSuccess,
        );
        widget.onSaved();
      } else {
        _showSnackBar(
          adminProvider.productsError ?? 'Lỗi khi tạo sản phẩm',
          ProductsDesign.accentError,
        );
      }
    }
  }

  void _addItem(String type) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ProductsDesign.backgroundCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ProductsDesign.radiusLg),
        ),
        title: Text(
          'Thêm ${type == 'size' ? 'Size' : 'Màu sắc'}',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 18,
            letterSpacing: -0.5,
          ),
        ),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: type == 'size' ? 'VD: S, M, L, XL' : 'VD: Đỏ, Xanh',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(ProductsDesign.radiusSm),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(ProductsDesign.radiusSm),
              borderSide: const BorderSide(
                color: ProductsDesign.primaryBlack,
                width: 2,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                setState(() {
                  if (type == 'size') {
                    _sizes.add(controller.text);
                  } else {
                    _colors.add(controller.text);
                  }
                });
                Navigator.pop(context);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: ProductsDesign.primaryBlack,
              foregroundColor: ProductsDesign.textOnDark,
            ),
            child: const Text('Thêm'),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePreview(_PendingImage pendingImage) {
    if (pendingImage.bytes is Uint8List) {
      // Check type for safety
      return Image.memory(
        pendingImage.bytes as Uint8List, // Cast to Uint8List
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.image_rounded),
      );
    } else if (pendingImage.path != null && !kIsWeb) {
      return Image.file(
        File(pendingImage.path!),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.image_rounded),
      );
    }
    return const Icon(Icons.image_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final modalWidth = screenWidth > 700 ? 680.0 : screenWidth * 0.95;

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: modalWidth,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        decoration: BoxDecoration(
          color: ProductsDesign.backgroundCard,
          borderRadius: BorderRadius.circular(ProductsDesign.radiusXl),
          boxShadow: ProductsDesign.modalShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(ProductsDesign.spacingLg),
              decoration: BoxDecoration(
                color: ProductsDesign.primaryBlack
                    .withValues(alpha: 0.03), // Used .withValues()
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(ProductsDesign.radiusXl),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: ProductsDesign.primaryBlack,
                      borderRadius:
                          BorderRadius.circular(ProductsDesign.radiusSm),
                    ),
                    child: Icon(
                      _isEditing ? Icons.edit_rounded : Icons.add_box_rounded,
                      color: ProductsDesign.textOnDark,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: ProductsDesign.spacingMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isEditing
                              ? 'Chỉnh Sửa Sản Phẩm'
                              : 'Thêm Sản Phẩm Mới',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _isEditing
                              ? 'Cập nhật thông tin sản phẩm'
                              : 'Điền thông tin sản phẩm mới',
                          style: const TextStyle(
                            color: ProductsDesign.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: widget.onCancel,
                    style: IconButton.styleFrom(
                      backgroundColor: ProductsDesign.borderGray
                          .withValues(alpha: 0.5), // Used .withValues()
                      foregroundColor: ProductsDesign.primaryGray,
                    ),
                  ),
                ],
              ),
            ),

            // Form
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(ProductsDesign.spacingLg),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Name
                      _buildTextField(
                        controller: _nameController,
                        label: 'Tên sản phẩm',
                        hint: 'Nhập tên sản phẩm',
                        isRequired: true,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Vui lòng nhập tên sản phẩm';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: ProductsDesign.spacingMd),

                      // Price row
                      LayoutBuilder(
                        builder: (context, constraints) {
                          if (constraints.maxWidth < 500) {
                            return Column(
                              children: [
                                _buildTextField(
                                  controller: _priceController,
                                  label: 'Giá gốc',
                                  hint: '0',
                                  isRequired: true,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly
                                  ],
                                  validator: (value) {
                                    if (value == null ||
                                        double.tryParse(value) == null ||
                                        (double.tryParse(value) ?? 0) <= 0) {
                                      return 'Giá phải lớn hơn 0';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(
                                    height: ProductsDesign.spacingMd),
                                _buildTextField(
                                  controller: _discountPriceController,
                                  label: 'Giá khuyến mãi',
                                  hint: 'Để trống nếu không KM',
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly
                                  ],
                                ),
                                const SizedBox(
                                    height: ProductsDesign.spacingMd),
                                _buildTextField(
                                  controller: _stockController,
                                  label: 'Tồn kho',
                                  hint: '0',
                                  isRequired: true,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly
                                  ],
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Vui lòng nhập tồn kho';
                                    }
                                    return null;
                                  },
                                ),
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(
                                child: _buildTextField(
                                  controller: _priceController,
                                  label: 'Giá gốc',
                                  hint: '0',
                                  isRequired: true,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly
                                  ],
                                  validator: (value) {
                                    if (value == null ||
                                        double.tryParse(value) == null ||
                                        (double.tryParse(value) ?? 0) <= 0) {
                                      return 'Giá phải lớn hơn 0';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: ProductsDesign.spacingMd),
                              Expanded(
                                child: _buildTextField(
                                  controller: _discountPriceController,
                                  label: 'Giá khuyến mãi',
                                  hint: 'Để trống nếu không KM',
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly
                                  ],
                                ),
                              ),
                              const SizedBox(width: ProductsDesign.spacingMd),
                              Expanded(
                                child: _buildTextField(
                                  controller: _stockController,
                                  label: 'Tồn kho',
                                  hint: '0',
                                  isRequired: true,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly
                                  ],
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Vui lòng nhập tồn kho';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: ProductsDesign.spacingMd),

                      // Category
                      Consumer<AdminProvider>(
                        builder: (context, adminProvider, child) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Danh mục *',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: ProductsDesign.textPrimary,
                                ),
                              ),
                              const SizedBox(height: ProductsDesign.spacingSm),
                              DropdownButtonFormField<int?>(
                                // Fixed: Used initialValue instead of value when editing
                                initialValue:
                                    _isEditing ? _selectedCategoryId : null,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  hintText: 'Chọn danh mục',
                                  filled: true,
                                  fillColor: ProductsDesign.backgroundLight,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(
                                        ProductsDesign.radiusSm),
                                    borderSide: BorderSide.none,
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(
                                        ProductsDesign.radiusSm),
                                    borderSide: const BorderSide(
                                      color: ProductsDesign.primaryBlack,
                                      width: 2,
                                    ),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: ProductsDesign.spacingMd,
                                    vertical: ProductsDesign.spacingMd,
                                  ),
                                ),
                                items: adminProvider.categories.map((cat) {
                                  return DropdownMenuItem<int?>(
                                    key: ValueKey(cat.id), // Added ValueKey
                                    value: cat.id,
                                    child: Text(cat.name),
                                  );
                                }).toList(),
                                onChanged: (value) {
                                  setState(() => _selectedCategoryId = value);
                                },
                                validator: (value) {
                                  if (value == null) {
                                    return 'Vui lòng chọn danh mục';
                                  }
                                  return null;
                                },
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: ProductsDesign.spacingMd),

                      // Description
                      _buildTextField(
                        controller: _descriptionController,
                        label: 'Mô tả',
                        hint: 'Nhập mô tả sản phẩm',
                        maxLines: 3,
                      ),
                      const SizedBox(height: ProductsDesign.spacingLg),

                      // Images Section
                      _buildSectionHeader(
                        title: 'Hình ảnh (tối đa 4)',
                        isRequired: true,
                        onAdd: _showImageSourceBottomSheet,
                      ),
                      const SizedBox(height: ProductsDesign.spacingMd),
                      _buildImagesGrid(),
                      const SizedBox(height: ProductsDesign.spacingLg),

                      // Model 3D Section
                      _buildSectionHeader(
                        title: 'Mô hình 3D',
                        subtitle: 'Chỉ chấp nhận .glb, .gltf, .fbx',
                      ),
                      const SizedBox(height: ProductsDesign.spacingMd),
                      _buildModel3dSection(),
                      const SizedBox(height: ProductsDesign.spacingLg),

                      // Sizes Section
                      _buildSectionHeader(
                        title: 'Sizes',
                        onAdd: () => _addItem('size'),
                      ),
                      const SizedBox(height: ProductsDesign.spacingSm),
                      _buildChipsList(_sizes, 'size'),
                      const SizedBox(height: ProductsDesign.spacingMd),

                      // Colors Section
                      _buildSectionHeader(
                        title: 'Màu sắc',
                        onAdd: () => _addItem('color'),
                      ),
                      const SizedBox(height: ProductsDesign.spacingSm),
                      _buildChipsList(_colors, 'color'),
                    ],
                  ),
                ),
              ),
            ),

            // Actions
            Container(
              padding: const EdgeInsets.all(ProductsDesign.spacingLg),
              decoration: BoxDecoration(
                color: ProductsDesign.backgroundLight,
                // Fixed: Thêm const
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(ProductsDesign.radiusXl),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isLoading ? null : widget.onCancel,
                    style: TextButton.styleFrom(
                      foregroundColor: ProductsDesign.textSecondary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: ProductsDesign.spacingLg,
                        vertical: ProductsDesign.spacingMd,
                      ),
                    ),
                    child: const Text('Hủy'),
                  ),
                  const SizedBox(width: ProductsDesign.spacingMd),
                  ElevatedButton(
                    onPressed: _isLoading || _isUploading ? null : _handleSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ProductsDesign.primaryBlack,
                      foregroundColor: ProductsDesign.textOnDark,
                      disabledBackgroundColor: ProductsDesign.lightGray,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: ProductsDesign.spacingXl,
                        vertical: ProductsDesign.spacingMd,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(ProductsDesign.radiusSm),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: ProductsDesign.textOnDark,
                            ),
                          )
                        : const Text(
                            'Cập nhật',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    bool isRequired = false,
    int maxLines = 1,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label${isRequired ? ' *' : ''}',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: ProductsDesign.textPrimary,
          ),
        ),
        const SizedBox(height: ProductsDesign.spacingSm),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          validator: validator,
          style: const TextStyle(
            color: ProductsDesign.textPrimary,
            fontSize: 15,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: ProductsDesign.lightGray),
            filled: true,
            fillColor: ProductsDesign.backgroundLight,
            border: OutlineInputBorder(
              // Fixed: Thêm const
              borderRadius: const BorderRadius.all(
                  Radius.circular(ProductsDesign.radiusSm)),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              // Fixed: Thêm const
              borderRadius: const BorderRadius.all(
                  Radius.circular(ProductsDesign.radiusSm)),
              borderSide: const BorderSide(
                color: ProductsDesign.primaryBlack,
                width: 2,
              ),
            ),
            errorBorder: OutlineInputBorder(
              // Fixed: Thêm const
              borderRadius: const BorderRadius.all(
                  Radius.circular(ProductsDesign.radiusSm)),
              borderSide: const BorderSide(
                color: ProductsDesign.accentError,
                width: 1,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: ProductsDesign.spacingMd,
              vertical: ProductsDesign.spacingMd,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader({
    required String title,
    String? subtitle,
    bool isRequired = false,
    VoidCallback? onAdd,
  }) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$title${isRequired ? ' *' : ''}',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: ProductsDesign.textPrimary,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: ProductsDesign.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        if (onAdd != null)
          IconButton(
            onPressed: onAdd,
            icon: const Icon(Icons.add_circle_rounded),
            color: ProductsDesign.primaryBlack,
            iconSize: 24,
          ),
      ],
    );
  }

  Widget _buildImagesGrid() {
    return Wrap(
      spacing: ProductsDesign.spacingMd,
      runSpacing: ProductsDesign.spacingMd,
      children: [
        // Existing images
        ..._imageUrls.asMap().entries.map((entry) {
          return _ImageThumbnail(
            imageUrl: entry.value,
            onRemove: () => _removeImage(entry.key),
          );
        }),
        // Pending images
        ..._pendingImages.map((pending) {
          return Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: ProductsDesign.backgroundLight,
              // Fixed: Thêm const
              borderRadius: const BorderRadius.all(
                  Radius.circular(ProductsDesign.radiusSm)),
            ),
            child: Stack(
              children: [
                ClipRRect(
                  // Fixed: Thêm const
                  borderRadius: const BorderRadius.all(
                      Radius.circular(ProductsDesign.radiusSm)),
                  child: _buildImagePreview(pending),
                ),
                const Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: ProductsDesign.primaryBlack,
                  ),
                ),
              ],
            ),
          );
        }),
        // Add button
        if (_imageUrls.length + _pendingImages.length < 4)
          InkWell(
            onTap: _showImageSourceBottomSheet,
            borderRadius: BorderRadius.circular(ProductsDesign.radiusSm),
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: ProductsDesign.backgroundLight,
                // Fixed: Thêm const
                borderRadius: const BorderRadius.all(
                    Radius.circular(ProductsDesign.radiusSm)),
                border: Border.all(
                  color: ProductsDesign.borderGray,
                  width: 2,
                  style: BorderStyle.solid,
                ),
              ),
              child: const Icon(
                Icons.add_photo_alternate_rounded,
                color: ProductsDesign.lightGray,
                size: 28,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildModel3dSection() {
    if (_model3dUrl != null) {
      return Container(
        padding: const EdgeInsets.all(ProductsDesign.spacingMd),
        decoration: BoxDecoration(
          color: ProductsDesign.accentInfo
              .withValues(alpha: 0.05), // Used .withValues()
          borderRadius: BorderRadius.circular(ProductsDesign.radiusSm),
          border: Border.all(
            color: ProductsDesign.accentInfo
                .withValues(alpha: 0.2), // Used .withValues()
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: ProductsDesign.accentInfo
                    .withValues(alpha: 0.1), // Used .withValues()
                borderRadius: BorderRadius.circular(ProductsDesign.radiusXs),
              ),
              child: const Icon(
                Icons.view_in_ar_rounded,
                color: ProductsDesign.accentInfo,
                size: 22,
              ),
            ),
            const SizedBox(width: ProductsDesign.spacingMd),
            const Expanded(
              // Added const to Expanded Text
              child: Text(
                'Đã đính kèm Model 3D',
                style: TextStyle(
                  color: ProductsDesign.accentInfo,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_rounded,
                  color: ProductsDesign.accentError),
              onPressed: _removeModel3d,
              tooltip: 'Xóa Model 3D',
            ),
          ],
        ),
      );
    }

    return ElevatedButton.icon(
      onPressed: _isUploading ? null : _pickAndUploadModel3d,
      icon: _isUploading
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: ProductsDesign.textOnDark,
              ),
            )
          : const Icon(Icons.upload_file_rounded, size: 20),
      label: const Text('Upload Model 3D'),
      style: ElevatedButton.styleFrom(
        backgroundColor: ProductsDesign.primaryGray,
        foregroundColor: ProductsDesign.textOnDark,
        elevation: 0,
        padding: const EdgeInsets.symmetric(
          horizontal: ProductsDesign.spacingMd,
          vertical: ProductsDesign.spacingMd,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ProductsDesign.radiusSm),
        ),
      ),
    );
  }

  Widget _buildChipsList(List<String> items, String type) {
    if (items.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(ProductsDesign.spacingMd),
        decoration: BoxDecoration(
          color: ProductsDesign.backgroundLight,
          // Fixed: Thêm const
          borderRadius:
              const BorderRadius.all(Radius.circular(ProductsDesign.radiusSm)),
        ),
        child: Text(
          'Chưa có ${type == 'size' ? 'size' : 'màu sắc'} nào',
          style: const TextStyle(
            color: ProductsDesign.lightGray,
            fontSize: 13,
          ),
        ),
      );
    }

    return Wrap(
      spacing: ProductsDesign.spacingSm,
      runSpacing: ProductsDesign.spacingSm,
      children: items.asMap().entries.map((entry) {
        return Chip(
          label: Text(
            entry.value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          deleteIcon: const Icon(Icons.close_rounded, size: 16),
          onDeleted: () {
            setState(() {
              if (type == 'size') {
                _sizes.removeAt(entry.key);
              } else {
                _colors.removeAt(entry.key);
              }
            });
          },
          backgroundColor: ProductsDesign.backgroundLight,
          side: BorderSide.none,
          // Fixed: Thêm const
          shape: const RoundedRectangleBorder(
            borderRadius:
                BorderRadius.all(Radius.circular(ProductsDesign.radiusFull)),
          ),
        );
      }).toList(),
    );
  }
}

// ==================== IMAGE THUMBNAIL ====================
class _ImageThumbnail extends StatelessWidget {
  final String imageUrl;
  final VoidCallback onRemove;

  const _ImageThumbnail({
    required this.imageUrl,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          // Fixed: Thêm const
          borderRadius:
              const BorderRadius.all(Radius.circular(ProductsDesign.radiusSm)),
          child: Image.network(
            imageUrl,
            width: 80,
            height: 80,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              width: 80,
              height: 80,
              color: ProductsDesign.backgroundLight,
              child: const Icon(
                Icons.image_not_supported_rounded,
                color: ProductsDesign.lightGray,
              ),
            ),
          ),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: InkWell(
            onTap: onRemove,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: ProductsDesign.accentError,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.close_rounded,
                color: ProductsDesign.textOnDark,
                size: 14,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ==================== IMAGE SOURCE OPTION ====================
class _ImageSourceOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ImageSourceOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(ProductsDesign.radiusMd),
      child: Container(
        padding: const EdgeInsets.all(ProductsDesign.spacingLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: ProductsDesign.primaryBlack
                    .withValues(alpha: 0.05), // Used .withValues()
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: ProductsDesign.primaryBlack,
                size: 28,
              ),
            ),
            const SizedBox(height: ProductsDesign.spacingMd),
            Text(
              label,
              style: const TextStyle(
                color: ProductsDesign.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
