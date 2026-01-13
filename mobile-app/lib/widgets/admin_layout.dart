// lib/widgets/admin_layout.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

/// Design System Colors - Admin Panel (Đen/Xám/Trắng)
class AdminDesign {
  // Primary Colors
  static const Color primaryBlack = Color(0xFF0D0D0D);
  static const Color primaryDark = Color(0xFF1A1A1A);
  static const Color primaryGray = Color(0xFF2D2D2D);

  // Secondary Colors
  static const Color secondaryGray = Color(0xFF4A4A4A);
  static const Color mediumGray = Color(0xFF6B6B6B);
  static const Color lightGray = Color(0xFF9A9A9A);
  static const Color borderGray = Color(0xFFE5E5E5);

  // Background Colors
  static const Color backgroundLight = Color(0xFFF8F9FA);
  static const Color backgroundCard = Color(0xFFFFFFFF);
  static const Color backgroundDark = Color(0xFF121212);

  // Accent Colors
  static const Color accentPrimary = Color(0xFF3B3B3B);
  static const Color accentSuccess = Color(0xFF22C55E);
  static const Color accentError = Color(0xFFEF4444);
  static const Color accentWarning = Color(0xFFF59E0B);
  static const Color accentInfo = Color(0xFF3B82F6);

  // Text Colors
  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF6B6B6B);
  static const Color textLight = Color(0xFF9A9A9A);
  static const Color textOnDark = Color(0xFFFFFFFF);
  static const Color textOnDarkSecondary = Color(0xFFB0B0B0);

  // Gradient
  static const LinearGradient sidebarGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF1A1A1A),
      Color(0xFF0D0D0D),
    ],
  );

  // Shadows
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];

  static List<BoxShadow> get elevatedShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.08),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ];

  // Border Radius
  static const double radiusXs = 6.0;
  static const double radiusSm = 10.0;
  static const double radiusMd = 14.0;
  static const double radiusLg = 18.0;
  static const double radiusXl = 24.0;
  static const double radiusFull = 100.0;

  // Spacing
  static const double spacingXs = 4.0;
  static const double spacingSm = 8.0;
  static const double spacingMd = 16.0;
  static const double spacingLg = 24.0;
  static const double spacingXl = 32.0;
}

/// AdminLayout - Layout chính cho Admin Dashboard
class AdminLayout extends StatefulWidget {
  final Widget child;
  final String title;
  final List<Widget>? actions;

  const AdminLayout({
    super.key,
    required this.child,
    required this.title,
    this.actions,
  });

  @override
  State<AdminLayout> createState() => _AdminLayoutState();
}

class _AdminLayoutState extends State<AdminLayout>
    with SingleTickerProviderStateMixin {
  bool _isSidebarExpanded = false;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late AnimationController _animationController;

  final List<AdminMenuItem> _menuItems = const [
    AdminMenuItem(
      title: 'Bảng điều khiển',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard_rounded,
      route: '/admin',
    ),
    AdminMenuItem(
      title: 'Sản phẩm',
      icon: Icons.inventory_2_outlined,
      selectedIcon: Icons.inventory_2_rounded,
      route: '/admin/products',
    ),
    AdminMenuItem(
      title: 'Danh mục',
      icon: Icons.category_outlined,
      selectedIcon: Icons.category_rounded,
      route: '/admin/categories',
    ),
    AdminMenuItem(
      title: 'Đơn hàng',
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long_rounded,
      route: '/admin/orders',
    ),
    AdminMenuItem(
      title: 'Khách hàng',
      icon: Icons.people_outline_rounded,
      selectedIcon: Icons.people_rounded,
      route: '/admin/users',
    ),
    AdminMenuItem(
      title: 'Khuyến mãi',
      icon: Icons.local_offer_outlined,
      selectedIcon: Icons.local_offer_rounded,
      route: '/admin/coupons',
    ),
    AdminMenuItem(
      title: 'Thống kê',
      icon: Icons.analytics_outlined,
      selectedIcon: Icons.analytics_rounded,
      route: '/admin/statistics',
    ),
    AdminMenuItem(
      title: 'Bài viết',
      icon: Icons.article_outlined,
      selectedIcon: Icons.article_rounded,
      route: '/admin/posts',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 250),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final user = authProvider.user;
        final isAdmin = user?.role == 'admin';

        if (!authProvider.isAuthenticated || !isAdmin) {
          return _buildAccessDenied(context);
        }

        final screenWidth = MediaQuery.of(context).size.width;
        final isMobile = screenWidth < 768;

        if (isMobile) {
          return _buildMobileLayout(context, user);
        }

        return _buildDesktopLayout(context, user);
      },
    );
  }

  Widget _buildAccessDenied(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminDesign.backgroundLight,
      body: Center(
        child: Container(
          padding: const EdgeInsets.all(AdminDesign.spacingXl),
          margin: const EdgeInsets.all(AdminDesign.spacingLg),
          decoration: BoxDecoration(
            color: AdminDesign.backgroundCard,
            borderRadius: BorderRadius.circular(AdminDesign.radiusXl),
            boxShadow: AdminDesign.cardShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(AdminDesign.spacingLg),
                decoration: BoxDecoration(
                  color: AdminDesign.primaryBlack.withValues(alpha: 0.05),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_outline_rounded,
                  size: 64,
                  color: AdminDesign.primaryGray,
                ),
              ),
              const SizedBox(height: AdminDesign.spacingLg),
              const Text(
                'Truy cập bị từ chối',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AdminDesign.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: AdminDesign.spacingSm),
              const Text(
                'Bạn cần quyền Admin để truy cập trang này',
                style: TextStyle(
                  color: AdminDesign.textSecondary,
                  fontSize: 15,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AdminDesign.spacingLg),
              ElevatedButton.icon(
                onPressed: () =>
                    Navigator.of(context).pushReplacementNamed('/'),
                icon: const Icon(Icons.home_rounded, size: 20),
                label: const Text('Về trang chủ'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminDesign.primaryBlack,
                  foregroundColor: AdminDesign.textOnDark,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AdminDesign.spacingLg,
                    vertical: AdminDesign.spacingMd,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AdminDesign.radiusSm),
                  ),
                  elevation: 0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileLayout(BuildContext context, dynamic user) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AdminDesign.backgroundLight,
      appBar: AppBar(
        title: Text(
          widget.title,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 18,
            letterSpacing: -0.5,
          ),
        ),
        backgroundColor: AdminDesign.primaryBlack,
        foregroundColor: AdminDesign.textOnDark,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        actions: widget.actions,
      ),
      drawer: _buildDrawer(context, user),
      body: widget.child,
    );
  }

  Widget _buildDesktopLayout(BuildContext context, dynamic user) {
    final sidebarWidth = _isSidebarExpanded ? 260.0 : 80.0;

    return Scaffold(
      backgroundColor: AdminDesign.backgroundLight,
      body: Row(
        children: [
          // Sidebar
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            width: sidebarWidth,
            child: _buildSidebar(context, user),
          ),

          // Main content
          Expanded(
            child: Column(
              children: [
                _buildTopBar(context, user),
                Expanded(child: widget.child),
                _buildFooter(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer(BuildContext context, dynamic user) {
    return Drawer(
      backgroundColor: AdminDesign.primaryBlack,
      elevation: 0,
      child: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(AdminDesign.spacingLg),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AdminDesign.radiusMd),
                    ),
                    child: const Icon(
                      Icons.admin_panel_settings_rounded,
                      color: AdminDesign.textOnDark,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: AdminDesign.spacingMd),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Admin Panel',
                        style: TextStyle(
                          color: AdminDesign.textOnDark,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                        ),
                      ),
                      Text(
                        'Thời Trang XYZ',
                        style: TextStyle(
                          color: AdminDesign.textOnDarkSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Divider(color: Colors.white.withValues(alpha: 0.1), height: 1),

            // Menu items
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(
                  vertical: AdminDesign.spacingMd,
                  horizontal: AdminDesign.spacingSm,
                ),
                itemCount: _menuItems.length,
                itemBuilder: (context, index) {
                  final item = _menuItems[index];
                  final isSelected = _isRouteSelected(item.route);

                  return _buildMenuItem(
                    context,
                    item,
                    isSelected,
                    isExpanded: true,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.of(context).pushReplacementNamed(item.route);
                    },
                  );
                },
              ),
            ),

            // User info
            _buildUserInfo(user, isExpanded: true),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebar(BuildContext context, dynamic user) {
    return Container(
      decoration: const BoxDecoration(
        gradient: AdminDesign.sidebarGradient,
      ),
      child: Column(
        children: [
          // Header
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            padding: EdgeInsets.all(_isSidebarExpanded
                ? AdminDesign.spacingLg
                : AdminDesign.spacingMd),
            child: Row(
              mainAxisAlignment: _isSidebarExpanded
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AdminDesign.radiusMd),
                  ),
                  child: const Icon(
                    Icons.admin_panel_settings_rounded,
                    color: AdminDesign.textOnDark,
                    size: 22,
                  ),
                ),
                if (_isSidebarExpanded) ...[
                  const SizedBox(width: AdminDesign.spacingMd),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Admin Panel',
                          style: TextStyle(
                            color: AdminDesign.textOnDark,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                          ),
                        ),
                        Text(
                          'Thời Trang XYZ',
                          style: TextStyle(
                            color: AdminDesign.textOnDarkSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Toggle button
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: AdminDesign.spacingSm),
            child: InkWell(
              onTap: () {
                setState(() {
                  _isSidebarExpanded = !_isSidebarExpanded;
                });
              },
              borderRadius: BorderRadius.circular(AdminDesign.radiusSm),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AdminDesign.spacingMd,
                  vertical: AdminDesign.spacingSm,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(AdminDesign.radiusSm),
                ),
                child: Row(
                  mainAxisAlignment: _isSidebarExpanded
                      ? MainAxisAlignment.spaceBetween
                      : MainAxisAlignment.center,
                  children: [
                    if (_isSidebarExpanded)
                      const Text(
                        'Thu gọn',
                        style: TextStyle(
                          color: AdminDesign.textOnDarkSecondary,
                          fontSize: 13,
                        ),
                      ),
                    Icon(
                      _isSidebarExpanded
                          ? Icons.chevron_left_rounded
                          : Icons.chevron_right_rounded,
                      color: AdminDesign.textOnDarkSecondary,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: AdminDesign.spacingMd),
          Divider(color: Colors.white.withValues(alpha: 0.08), height: 1),

          // Menu items
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(
                vertical: AdminDesign.spacingMd,
                horizontal: AdminDesign.spacingSm,
              ),
              itemCount: _menuItems.length,
              itemBuilder: (context, index) {
                final item = _menuItems[index];
                final isSelected = _isRouteSelected(item.route);

                return _buildMenuItem(
                  context,
                  item,
                  isSelected,
                  isExpanded: _isSidebarExpanded,
                  onTap: () {
                    Navigator.of(context).pushReplacementNamed(item.route);
                  },
                );
              },
            ),
          ),

          // User info
          _buildUserInfo(user, isExpanded: _isSidebarExpanded),
        ],
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context,
    AdminMenuItem item,
    bool isSelected, {
    required bool isExpanded,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: isExpanded ? '' : item.title,
      child: Padding(
        padding: const EdgeInsets.only(bottom: AdminDesign.spacingXs),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AdminDesign.radiusSm),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: EdgeInsets.symmetric(
                horizontal:
                    isExpanded ? AdminDesign.spacingMd : AdminDesign.spacingSm,
                vertical: AdminDesign.spacingSm + 2,
              ),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(AdminDesign.radiusSm),
                border: isSelected
                    ? Border.all(color: Colors.white.withValues(alpha: 0.1))
                    : null,
              ),
              child: Row(
                mainAxisAlignment: isExpanded
                    ? MainAxisAlignment.start
                    : MainAxisAlignment.center,
                children: [
                  Icon(
                    isSelected ? item.selectedIcon : item.icon,
                    color: isSelected
                        ? AdminDesign.textOnDark
                        : AdminDesign.textOnDarkSecondary,
                    size: 22,
                  ),
                  if (isExpanded) ...[
                    const SizedBox(width: AdminDesign.spacingMd),
                    Expanded(
                      child: Text(
                        item.title,
                        style: TextStyle(
                          color: isSelected
                              ? AdminDesign.textOnDark
                              : AdminDesign.textOnDarkSecondary,
                          fontSize: 14,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w400,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    if (isSelected)
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AdminDesign.accentSuccess,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUserInfo(dynamic user, {required bool isExpanded}) {
    return Container(
      padding: EdgeInsets.all(
          isExpanded ? AdminDesign.spacingMd : AdminDesign.spacingSm),
      margin: const EdgeInsets.all(AdminDesign.spacingSm),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(AdminDesign.radiusMd),
      ),
      child: isExpanded
          ? Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.white.withValues(alpha: 0.1),
                  child: Text(
                    (user?.name ?? 'A')[0].toUpperCase(),
                    style: const TextStyle(
                      color: AdminDesign.textOnDark,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: AdminDesign.spacingSm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.name ?? 'Admin',
                        style: const TextStyle(
                          color: AdminDesign.textOnDark,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        user?.email ?? '',
                        style: const TextStyle(
                          color: AdminDesign.textOnDarkSecondary,
                          fontSize: 11,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.logout_rounded,
                    color: AdminDesign.textOnDarkSecondary,
                    size: 20,
                  ),
                  onPressed: () => _handleLogout(context),
                  tooltip: 'Đăng xuất',
                  style: IconButton.styleFrom(
                    padding: const EdgeInsets.all(8),
                  ),
                ),
              ],
            )
          : Column(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.white.withValues(alpha: 0.1),
                  child: Text(
                    (user?.name ?? 'A')[0].toUpperCase(),
                    style: const TextStyle(
                      color: AdminDesign.textOnDark,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(height: AdminDesign.spacingSm),
                IconButton(
                  icon: const Icon(
                    Icons.logout_rounded,
                    color: AdminDesign.textOnDarkSecondary,
                    size: 20,
                  ),
                  onPressed: () => _handleLogout(context),
                  tooltip: 'Đăng xuất',
                  style: IconButton.styleFrom(
                    padding: const EdgeInsets.all(8),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildTopBar(BuildContext context, dynamic user) {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: AdminDesign.spacingLg),
      decoration: BoxDecoration(
        color: AdminDesign.backgroundCard,
        border: Border(
          bottom: BorderSide(
            color: AdminDesign.borderGray.withValues(alpha: 0.5),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // Page Title
          Text(
            widget.title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AdminDesign.textPrimary,
              letterSpacing: -0.5,
            ),
          ),

          const Spacer(),

          // Actions
          if (widget.actions != null) ...widget.actions!,

          const SizedBox(width: AdminDesign.spacingMd),

          // Notifications
          _TopBarIconButton(
            icon: Icons.notifications_outlined,
            badgeCount: 3,
            onTap: () {},
          ),

          const SizedBox(width: AdminDesign.spacingSm),

          // User Avatar
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AdminDesign.spacingMd,
              vertical: AdminDesign.spacingSm,
            ),
            decoration: BoxDecoration(
              color: AdminDesign.primaryBlack.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(AdminDesign.radiusFull),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: AdminDesign.primaryBlack,
                  child: Text(
                    (user?.name ?? 'A')[0].toUpperCase(),
                    style: const TextStyle(
                      color: AdminDesign.textOnDark,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: AdminDesign.spacingSm),
                Text(
                  user?.name ?? 'Admin',
                  style: const TextStyle(
                    color: AdminDesign.textPrimary,
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: AdminDesign.spacingMd,
        horizontal: AdminDesign.spacingLg,
      ),
      decoration: BoxDecoration(
        color: AdminDesign.backgroundCard,
        border: Border(
          top: BorderSide(
            color: AdminDesign.borderGray.withValues(alpha: 0.5),
            width: 1,
          ),
        ),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '© 2025 Thời Trang XYZ. All rights reserved.',
            style: TextStyle(
              color: AdminDesign.textLight,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  bool _isRouteSelected(String route) {
    final currentRoute = ModalRoute.of(context)?.settings.name;
    if (currentRoute == null) return false;

    if (route == '/admin' && currentRoute == '/admin') {
      return true;
    }

    return currentRoute.startsWith(route) && route != '/admin';
  }

  void _handleLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AdminDesign.backgroundCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AdminDesign.radiusLg),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AdminDesign.accentWarning.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AdminDesign.radiusSm),
              ),
              child: const Icon(
                Icons.logout_rounded,
                color: AdminDesign.accentWarning,
                size: 20,
              ),
            ),
            const SizedBox(width: AdminDesign.spacingMd),
            const Text(
              'Đăng xuất',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        content: const Text(
          'Bạn có chắc chắn muốn đăng xuất khỏi hệ thống?',
          style: TextStyle(
            color: AdminDesign.textSecondary,
            fontSize: 15,
          ),
        ),
        actionsPadding: const EdgeInsets.all(AdminDesign.spacingMd),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            style: TextButton.styleFrom(
              foregroundColor: AdminDesign.textSecondary,
              padding: const EdgeInsets.symmetric(
                horizontal: AdminDesign.spacingMd,
                vertical: AdminDesign.spacingSm,
              ),
            ),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Provider.of<AuthProvider>(context, listen: false).logout();
              Navigator.of(context).pushReplacementNamed('/login');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminDesign.accentError,
              foregroundColor: AdminDesign.textOnDark,
              elevation: 0,
              padding: const EdgeInsets.symmetric(
                horizontal: AdminDesign.spacingMd,
                vertical: AdminDesign.spacingSm,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AdminDesign.radiusSm),
              ),
            ),
            child: const Text(
              'Đăng xuất',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

// Top Bar Icon Button Widget
class _TopBarIconButton extends StatelessWidget {
  final IconData icon;
  final int badgeCount;
  final VoidCallback onTap;

  const _TopBarIconButton({
    required this.icon,
    required this.badgeCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AdminDesign.radiusSm),
      child: Container(
        padding: const EdgeInsets.all(AdminDesign.spacingSm),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Icon(
              Icons.notifications_outlined,
              color: AdminDesign.textSecondary,
              size: 24,
            ),
            if (badgeCount > 0)
              Positioned(
                right: -4,
                top: -4,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: AdminDesign.accentError,
                    shape: BoxShape.circle,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 16,
                    minHeight: 16,
                  ),
                  child: Text(
                    badgeCount > 9 ? '9+' : badgeCount.toString(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AdminDesign.textOnDark,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      height: 1.0,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class AdminMenuItem {
  final String title;
  final IconData icon;
  final IconData selectedIcon;
  final String route;

  const AdminMenuItem({
    required this.title,
    required this.icon,
    required this.selectedIcon,
    required this.route,
  });
}
