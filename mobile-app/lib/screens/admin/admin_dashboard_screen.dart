// lib/screens/admin/admin_dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/admin_provider.dart';
import '../../widgets/admin_layout.dart';

/// Design System Colors
// ... (Giữ nguyên DashboardDesign)

class DashboardDesign {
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
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4)),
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

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});
  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    final adminProvider = Provider.of<AdminProvider>(context, listen: false);
    await Future.wait(
        [adminProvider.fetchAllProducts(), adminProvider.fetchCategories()]);
  }

  @override
  Widget build(BuildContext context) {
    return AdminLayout(
      title: 'Bảng Điều Khiển',
      child: Consumer<AdminProvider>(
        builder: (context, adminProvider, child) {
          final screenWidth = MediaQuery.of(context).size.width;
          final isMobile = screenWidth < 768;
          return RefreshIndicator(
            onRefresh: _loadData,
            color: DashboardDesign.primaryBlack,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.all(isMobile
                  ? DashboardDesign.spacingMd
                  : DashboardDesign.spacingLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  SizedBox(
                      height: isMobile
                          ? DashboardDesign.spacingLg
                          : DashboardDesign.spacingXl),
                  _buildStatsCards(adminProvider, isMobile),
                  SizedBox(
                      height: isMobile
                          ? DashboardDesign.spacingLg
                          : DashboardDesign.spacingXl),
                  _buildQuickActions(context),
                  SizedBox(
                      height: isMobile
                          ? DashboardDesign.spacingLg
                          : DashboardDesign.spacingXl),
                  _buildContentSection(adminProvider, isMobile),
                  const SizedBox(height: DashboardDesign.spacingXl),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: DashboardDesign.primaryBlack,
              borderRadius: BorderRadius.circular(DashboardDesign.radiusSm)),
          child: const Icon(Icons.waving_hand_rounded,
              color: DashboardDesign.textOnDark, size: 22),
        ),
        const SizedBox(width: DashboardDesign.spacingMd),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Chào mừng trở lại!',
                  style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: DashboardDesign.textPrimary,
                      letterSpacing: -0.5)),
              SizedBox(height: 4),
              Text('Tổng quan về hoạt động cửa hàng của bạn',
                  style: TextStyle(
                      fontSize: 14, color: DashboardDesign.textSecondary)),
            ],
          ),
        ),
      ],
    );
  }

Widget _buildStatsCards(AdminProvider adminProvider, bool isMobile) {
  final stats = adminProvider.stats;
  return LayoutBuilder(
    builder: (context, constraints) {
      // Tính toán số cột dựa trên chiều rộng màn hình
      final crossAxisCount = constraints.maxWidth > 1200 ? 4 : 2;
      
      // FIX: Giảm childAspectRatio để tăng chiều cao cho Card
      // Mobile: 1.1 - 1.2 là tỷ lệ đẹp để không bị tràn
      // Desktop: 1.3 - 1.4 giúp card cân đối hơn
      final childAspectRatio = isMobile ? 1.2 : 1.4; 

      return GridView.count(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: DashboardDesign.spacingMd,
        mainAxisSpacing: DashboardDesign.spacingMd,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: childAspectRatio,
        children: [
          _StatCard(
              icon: Icons.inventory_2_rounded,
              title: 'Tổng SP',
              value: stats.totalProducts.toString(),
              subtitle: '+12 tháng này', // Rút gọn để tránh tràn dòng
              trend: StatTrend.up,
              accentColor: DashboardDesign.primaryBlack),
          _StatCard(
              icon: Icons.warning_amber_rounded,
              title: 'Cần Nhập Thêm',
              value: '${stats.lowStock + stats.outOfStock}',
              subtitle: '${stats.outOfStock} hết hàng',
              trend: StatTrend.warning,
              accentColor: DashboardDesign.accentError),
          _StatCard(
              icon: Icons.account_balance_wallet_rounded,
              title: 'Giá Trị Kho',
              value: stats.formattedTotalValue,
              subtitle: 'Đơn vị: VNĐ',
              trend: StatTrend.up,
              accentColor: DashboardDesign.accentSuccess),
          _StatCard(
              icon: Icons.category_rounded,
              title: 'Danh Mục',
              value: adminProvider.categories.length.toString(),
              subtitle: 'Đang hoạt động',
              trend: StatTrend.neutral,
              accentColor: DashboardDesign.accentInfo),
        ],
      );
    },
  );
}

  Widget _buildQuickActions(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(DashboardDesign.spacingLg),
      decoration: BoxDecoration(
        color: DashboardDesign.backgroundCard,
        borderRadius: BorderRadius.circular(DashboardDesign.radiusLg),
        boxShadow: DashboardDesign.cardShadow,
        border: Border.all(
            color: DashboardDesign.borderGray.withValues(alpha: 0.5), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: DashboardDesign.primaryBlack.withValues(alpha: 0.05),
                    borderRadius:
                        BorderRadius.circular(DashboardDesign.radiusSm)),
                child: const Icon(Icons.flash_on_rounded,
                    color: DashboardDesign.primaryBlack, size: 20),
              ),
              const SizedBox(width: DashboardDesign.spacingMd),
              const Text('Thao Tác Nhanh',
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: DashboardDesign.textPrimary,
                      letterSpacing: -0.3)),
            ],
          ),
          const SizedBox(height: DashboardDesign.spacingLg),
          Wrap(
            spacing: DashboardDesign.spacingSm,
            runSpacing: DashboardDesign.spacingSm,
            children: [
              // Fixed: Sử dụng Navigator.pushNamed thay vì onTap trống
              _QuickActionChip(
                  icon: Icons.add_box_rounded,
                  label: 'Thêm Sản Phẩm',
                  onTap: () => Navigator.pushNamed(context, '/admin/products')),
              _QuickActionChip(
                  icon: Icons.category_rounded,
                  label: 'Quản Lý Danh Mục',
                  onTap: () =>
                      Navigator.pushNamed(context, '/admin/categories')),
              _QuickActionChip(
                  icon: Icons.receipt_long_rounded,
                  label: 'Xem Đơn Hàng',
                  onTap: () => Navigator.pushNamed(context, '/admin/orders')),
              _QuickActionChip(
                  icon: Icons.people_rounded,
                  label: 'Quản Lý Users',
                  onTap: () => Navigator.pushNamed(context, '/admin/users')),
              _QuickActionChip(
                  icon: Icons.local_offer_rounded,
                  label: 'Mã Giảm Giá',
                  onTap: () => Navigator.pushNamed(context, '/admin/coupons')),
              _QuickActionChip(
                  icon: Icons.analytics_rounded,
                  label: 'Thống Kê',
                  onTap: () =>
                      Navigator.pushNamed(context, '/admin/statistics')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContentSection(AdminProvider adminProvider, bool isMobile) {
    if (isMobile) {
      // Fixed: Sử dụng Column cho bố cục dọc trên mobile
      return Column(children: [
        _buildRecentProducts(adminProvider),
        const SizedBox(height: DashboardDesign.spacingMd),
        _buildLowStockAlert(adminProvider)
      ]);
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: _buildRecentProducts(adminProvider)),
      const SizedBox(width: DashboardDesign.spacingMd),
      Expanded(child: _buildLowStockAlert(adminProvider)),
    ]);
  }

  Widget _buildRecentProducts(AdminProvider adminProvider) {
    final recentProducts = adminProvider.allProducts.take(5).toList();
    return Container(
      padding: const EdgeInsets.all(DashboardDesign.spacingLg),
      decoration: BoxDecoration(
        color: DashboardDesign.backgroundCard,
        borderRadius: BorderRadius.circular(DashboardDesign.radiusLg),
        boxShadow: DashboardDesign.cardShadow,
        border: Border.all(
            color: DashboardDesign.borderGray.withValues(alpha: 0.5), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(children: [
                Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                        color: DashboardDesign.primaryBlack
                            .withValues(alpha: 0.05),
                        borderRadius:
                            BorderRadius.circular(DashboardDesign.radiusSm)),
                    child: const Icon(Icons.inventory_2_rounded,
                        color: DashboardDesign.primaryBlack, size: 20)),
                const SizedBox(width: DashboardDesign.spacingMd),
                const Text('Sản Phẩm Gần Đây',
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: DashboardDesign.textPrimary,
                        letterSpacing: -0.3)),
              ]),
              TextButton(
                onPressed: () =>
                    Navigator.pushNamed(context, '/admin/products'),
                style: TextButton.styleFrom(
                    foregroundColor: DashboardDesign.primaryBlack,
                    padding: const EdgeInsets.symmetric(
                        horizontal: DashboardDesign.spacingMd,
                        vertical: DashboardDesign.spacingSm)),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(width: 4),
                  Icon(Icons.arrow_forward_rounded, size: 16)
                ]),
              ),
            ],
          ),
          const SizedBox(height: DashboardDesign.spacingMd),
          if (adminProvider.isLoadingProducts)
            const Center(
                child: Padding(
                    padding: EdgeInsets.all(DashboardDesign.spacingXl),
                    child: CircularProgressIndicator(
                        color: DashboardDesign.primaryBlack, strokeWidth: 2)))
          else if (recentProducts.isEmpty)
            _buildEmptyState(
                icon: Icons.inventory_2_outlined,
                message: 'Chưa có sản phẩm nào')
          else
            ...recentProducts.map((product) => _ProductListTile(
                  imageUrl: product.thumbnail,
                  price: '${product.effectivePrice.toStringAsFixed(0)} đ',
                  stock: product.stock,
                  // Fixed: Rút gọn tên sản phẩm
                  name: product.name.length > 30
                      ? '${product.name.substring(0, 27)}...'
                      : product.name,
                )),
        ],
      ),
    );
  }

  Widget _buildLowStockAlert(AdminProvider adminProvider) {
    final lowStockProducts =
        adminProvider.allProducts.where((p) => p.stock <= 10).take(5).toList();
    return Container(
      padding: const EdgeInsets.all(DashboardDesign.spacingLg),
      decoration: BoxDecoration(
        color: DashboardDesign.backgroundCard,
        borderRadius: BorderRadius.circular(DashboardDesign.radiusLg),
        boxShadow: DashboardDesign.cardShadow,
        border: Border.all(
            color: DashboardDesign.borderGray.withValues(alpha: 0.5), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: DashboardDesign.accentWarning.withValues(alpha: 0.1),
                    borderRadius:
                        BorderRadius.circular(DashboardDesign.radiusSm)),
                child: const Icon(Icons.warning_amber_rounded,
                    color: DashboardDesign.accentWarning, size: 20)),
            const SizedBox(width: DashboardDesign.spacingMd),
            const Expanded(
                child: Text('Cảnh Báo Tồn Kho',
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: DashboardDesign.textPrimary,
                        letterSpacing: -0.3))),
          ]),
          const SizedBox(height: DashboardDesign.spacingMd),
          if (lowStockProducts.isEmpty)
            _buildSuccessState()
          else
            ...lowStockProducts.map((product) => _LowStockItem(
                // Fixed: Rút gọn tên sản phẩm
                name: product.name.length > 30
                    ? '${product.name.substring(0, 27)}...'
                    : product.name,
                stock: product.stock,
                onRestock: () =>
                    Navigator.pushNamed(context, '/admin/products'))),
        ],
      ),
    );
  }

  Widget _buildEmptyState({required IconData icon, required String message}) {
    return Center(
        child: Padding(
            padding: const EdgeInsets.all(DashboardDesign.spacingXl),
            child: Column(children: [
              Icon(icon, size: 48, color: DashboardDesign.lightGray),
              const SizedBox(height: DashboardDesign.spacingMd),
              Text(message,
                  style: const TextStyle(
                      color: DashboardDesign.textSecondary, fontSize: 14))
            ])));
  }

  Widget _buildSuccessState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(DashboardDesign.spacingXl),
        child: Column(children: [
          Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: DashboardDesign.accentSuccess.withValues(alpha: 0.1),
                  shape: BoxShape.circle),
              child: const Icon(Icons.check_circle_rounded,
                  color: DashboardDesign.accentSuccess, size: 40)),
          const SizedBox(height: DashboardDesign.spacingMd),
          const Text('Tất cả sản phẩm đều còn hàng!',
              style: TextStyle(
                  color: DashboardDesign.textSecondary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500)),
        ]),
      ),
    );
  }
}

enum StatTrend { up, down, neutral, warning }

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final String subtitle;
  final StatTrend trend;
  final Color accentColor;

  const _StatCard(
      {required this.icon,
      required this.title,
      required this.value,
      required this.subtitle,
      required this.trend,
      required this.accentColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(DashboardDesign.spacingMd),
      decoration: BoxDecoration(
          color: DashboardDesign.backgroundCard,
          borderRadius: BorderRadius.circular(DashboardDesign.radiusLg),
          boxShadow: DashboardDesign.cardShadow,
          border: Border.all(
              color: DashboardDesign.borderGray.withValues(alpha: 0.5),
              width: 1)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Row for Icon and Trend (Top Row)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                  padding: const EdgeInsets.all(8), // Fixed: Giảm padding icon
                  decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.1),
                      borderRadius:
                          BorderRadius.circular(DashboardDesign.radiusSm)),
                  child: Icon(icon,
                      color: accentColor, size: 20)), // Fixed: Giảm size icon
              _buildTrendIcon(),
            ],
          ),

          const SizedBox(height: 6), // Fixed: Khoảng cách giữa icon và giá trị

          // Row for Value and Title (Middle Section)
          Expanded(
            // Fixed: Dùng Expanded để bố cục giá trị và tiêu đề ngang hàng trên màn hình hẹp
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Text(
                    value,
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: DashboardDesign.textPrimary,
                        letterSpacing: -0.5),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),

                // Tiêu đề nhỏ (Tổng SP, Giá Trị Kho) nằm ngay bên dưới (không cần hiển thị ở đây)
                // Hoặc nếu muốn hiển thị ngang:
                // if (!isMobile) const SizedBox(width: DashboardDesign.spacingSm),
                // if (!isMobile)
                //   Text(title,
                //       style: TextStyle(fontSize: 13, color: DashboardDesign.textSecondary))
              ],
            ),
          ),

          const SizedBox(
              height: 2), // Fixed: Khoảng cách giữa giá trị và subtitle

          // Row for Title and Subtitle (Bottom Section - Dùng Column)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: DashboardDesign.textSecondary)),
              const SizedBox(height: 2),
              Text(subtitle,
                  style: const TextStyle(
                      fontSize: 12, color: DashboardDesign.textLight)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTrendIcon() {
    IconData trendIcon;
    Color trendColor;
    switch (trend) {
      case StatTrend.up:
        trendIcon = Icons.trending_up_rounded;
        trendColor = DashboardDesign.accentSuccess;
        break;
      case StatTrend.down:
        trendIcon = Icons.trending_down_rounded;
        trendColor = DashboardDesign.accentError;
        break;
      case StatTrend.warning:
        trendIcon = Icons.warning_amber_rounded;
        trendColor = DashboardDesign.accentWarning;
        break;
      case StatTrend.neutral:
        trendIcon = Icons.remove_rounded;
        trendColor = DashboardDesign.lightGray;
        break;
    }
    return Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
            color: trendColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(DashboardDesign.radiusXs)),
        child: Icon(trendIcon, color: trendColor, size: 16));
  }
}

class _QuickActionChip extends StatelessWidget {
  // ... (Giữ nguyên _QuickActionChip)
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionChip(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(DashboardDesign.radiusFull),
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: DashboardDesign.spacingMd,
              vertical: DashboardDesign.spacingSm + 2),
          decoration: BoxDecoration(
              color: DashboardDesign.primaryBlack.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(DashboardDesign.radiusFull),
              border: Border.all(
                  color: DashboardDesign.primaryBlack.withValues(alpha: 0.1),
                  width: 1)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: DashboardDesign.primaryBlack, size: 18),
            const SizedBox(width: DashboardDesign.spacingSm),
            Text(label,
                style: const TextStyle(
                    color: DashboardDesign.primaryBlack,
                    fontWeight: FontWeight.w600,
                    fontSize: 13))
          ]),
        ),
      ),
    );
  }
}

class _ProductListTile extends StatelessWidget {
  // ... (Giữ nguyên _ProductListTile)
  final String imageUrl;
  final String name;
  final String price;
  final int stock;

  const _ProductListTile(
      {required this.imageUrl,
      required this.name,
      required this.price,
      required this.stock});

  Color _getStockColor() {
    if (stock <= 0) return DashboardDesign.accentError;
    if (stock <= 10) return DashboardDesign.accentWarning;
    return DashboardDesign.accentSuccess;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: DashboardDesign.spacingSm),
      child: Container(
        padding: const EdgeInsets.all(DashboardDesign.spacingSm),
        decoration: BoxDecoration(
            color: DashboardDesign.backgroundLight,
            borderRadius: BorderRadius.circular(DashboardDesign.radiusSm)),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(DashboardDesign.radiusSm),
            child: Image.network(imageUrl,
                width: 48,
                height: 48,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) => Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                        color: DashboardDesign.borderGray,
                        borderRadius:
                            BorderRadius.circular(DashboardDesign.radiusSm)),
                    child: const Icon(Icons.image_not_supported_rounded,
                        size: 20, color: DashboardDesign.lightGray))),
          ),
          const SizedBox(width: DashboardDesign.spacingMd),
          Expanded(
              // Fixed: Expanded để tên sản phẩm không tràn
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: DashboardDesign.textPrimary,
                        fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(price,
                    style: const TextStyle(
                        color: DashboardDesign.textSecondary, fontSize: 13))
              ])),
          Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: DashboardDesign.spacingSm, vertical: 4),
              decoration: BoxDecoration(
                  color: _getStockColor().withValues(alpha: 0.1),
                  borderRadius:
                      BorderRadius.circular(DashboardDesign.radiusXs)),
              child: Text('Tồn: $stock',
                  style: TextStyle(
                      color: _getStockColor(),
                      fontSize: 12,
                      fontWeight: FontWeight.w600))),
        ]),
      ),
    );
  }
}

class _LowStockItem extends StatelessWidget {
  // ... (Giữ nguyên _LowStockItem)
  final String name;
  final int stock;
  final VoidCallback onRestock;

  const _LowStockItem(
      {required this.name, required this.stock, required this.onRestock});

  @override
  Widget build(BuildContext context) {
    final isOutOfStock = stock <= 0;
    final statusColor = isOutOfStock
        ? DashboardDesign.accentError
        : DashboardDesign.accentWarning;
    return Container(
      margin: const EdgeInsets.only(bottom: DashboardDesign.spacingSm),
      padding: const EdgeInsets.all(DashboardDesign.spacingMd),
      decoration: BoxDecoration(
          color: statusColor.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(DashboardDesign.radiusSm),
          border:
              Border.all(color: statusColor.withValues(alpha: 0.2), width: 1)),
      child: Row(children: [
        Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(DashboardDesign.radiusXs)),
            child: Icon(
                isOutOfStock
                    ? Icons.error_rounded
                    : Icons.warning_amber_rounded,
                color: statusColor,
                size: 18)),
        const SizedBox(width: DashboardDesign.spacingMd),
        Expanded(
            // Fixed: Expanded để tên sản phẩm không tràn
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name,
              style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: DashboardDesign.textPrimary,
                  fontSize: 14),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(isOutOfStock ? 'Hết hàng' : 'Còn $stock sản phẩm',
              style: TextStyle(
                  color: statusColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w500))
        ])),
        TextButton(
          onPressed: onRestock,
          style: TextButton.styleFrom(
              foregroundColor: DashboardDesign.primaryBlack,
              padding: const EdgeInsets.symmetric(
                  horizontal: DashboardDesign.spacingMd,
                  vertical: DashboardDesign.spacingSm),
              backgroundColor:
                  DashboardDesign.primaryBlack.withValues(alpha: 0.05),
              shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(DashboardDesign.radiusSm))),
          child: const Text('Nhập hàng',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }
}
