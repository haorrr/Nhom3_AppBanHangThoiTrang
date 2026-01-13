// lib/widgets/user_layout.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import '../providers/cart_provider.dart';
import '../utils/constants.dart';
import '../screens/cart_screen.dart';
import '../screens/about_screen.dart';
import '../screens/contact_screen.dart';

/// Design System Colors - Đen/Xám/Trắng
class AppDesign {
  // Primary Colors
  static const Color primaryBlack = Color(0xFF1A1A1A);
  static const Color primaryDark = Color(0xFF2D2D2D);
  static const Color primaryGray = Color(0xFF4A4A4A);

  // Secondary Colors
  static const Color secondaryGray = Color(0xFF6B6B6B);
  static const Color lightGray = Color(0xFF9A9A9A);
  static const Color borderGray = Color(0xFFE0E0E0);

  // Background Colors
  static const Color backgroundWhite = Color(0xFFFAFAFA);
  static const Color backgroundCard = Color(0xFFFFFFFF);
  static const Color backgroundDark = Color(0xFF121212);

  // Accent Colors (Subtle)
  static const Color accentSuccess = Color(0xFF2E7D32);
  static const Color accentError = Color(0xFFD32F2F);
  static const Color accentWarning = Color(0xFFF57C00);

  // Text Colors
  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF6B6B6B);
  static const Color textLight = Color(0xFF9A9A9A);
  static const Color textOnDark = Color(0xFFFFFFFF);

  // Shadows
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.02),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ];

  static List<BoxShadow> get navBarShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.08),
          blurRadius: 20,
          offset: const Offset(0, -4),
        ),
      ];

  // Border Radius
  static const double radiusXs = 6.0;
  static const double radiusSm = 10.0;
  static const double radiusMd = 14.0;
  static const double radiusLg = 20.0;
  static const double radiusXl = 28.0;
  static const double radiusFull = 100.0;

  // Spacing
  static const double spacingXs = 4.0;
  static const double spacingSm = 8.0;
  static const double spacingMd = 16.0;
  static const double spacingLg = 24.0;
  static const double spacingXl = 32.0;
}

class UserLayout extends StatefulWidget {
  final Widget body;
  final int currentIndex;
  final ValueChanged<int>? onNavItemTapped;
  final String? title;
  final bool showAppBar;
  final PreferredSizeWidget? customAppBar;
  final Widget? drawer;

  const UserLayout({
    super.key,
    required this.body,
    required this.currentIndex,
    this.onNavItemTapped,
    this.title,
    this.showAppBar = true,
    this.customAppBar,
    this.drawer,
  });

  @override
  State<UserLayout> createState() => _UserLayoutState();
}

class _UserLayoutState extends State<UserLayout>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _navigateToCart() {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const CartScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1.0, 0.0),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            )),
            child: child,
          );
        },
      ),
    );
  }

  void _navigateToAbout() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const AboutScreen()),
    );
  }

  void _navigateToContact() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const ContactScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: AppDesign.backgroundWhite,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );

    return Scaffold(
      backgroundColor: AppDesign.backgroundWhite,
      appBar: widget.showAppBar ? _buildAppBar(context) : null,
      extendBody: true,
      drawer: _buildDrawer(),
      body: SafeArea(
        bottom: false,
        child: widget.body,
      ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  Widget _buildDrawer() {
    if (widget.drawer != null) return widget.drawer!;

    return Drawer(
      backgroundColor: AppDesign.backgroundWhite,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(
          right: Radius.circular(AppDesign.radiusLg),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(AppDesign.spacingLg),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppDesign.primaryBlack,
                      borderRadius: BorderRadius.circular(AppDesign.radiusMd),
                    ),
                    child: const Icon(
                      Icons.store_rounded,
                      color: AppDesign.textOnDark,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: AppDesign.spacingMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          AppStrings.appName,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppDesign.textPrimary,
                            letterSpacing: -0.5,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Fashion & Lifestyle',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppDesign.textSecondary,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                    style: IconButton.styleFrom(
                      backgroundColor:
                          AppDesign.borderGray.withValues(alpha: 0.5),
                      foregroundColor: AppDesign.primaryGray,
                    ),
                  ),
                ],
              ),
            ),

            Divider(
              color: AppDesign.borderGray.withValues(alpha: 0.5),
              height: 1,
            ),

            const SizedBox(height: AppDesign.spacingMd),

            // Menu Items – dùng Expanded + ListView để tránh overflow
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDesign.spacingMd,
                ),
                children: [
                  _DrawerMenuItem(
                    icon: Icons.info_outline_rounded,
                    title: 'Về Chúng Tôi',
                    subtitle: 'Câu chuyện thương hiệu',
                    onTap: () {
                      Navigator.pop(context);
                      _navigateToAbout();
                    },
                  ),
                  _DrawerMenuItem(
                    icon: Icons.support_agent_rounded,
                    title: 'Liên Hệ & Hỗ Trợ',
                    subtitle: 'Hỗ trợ khách hàng 24/7',
                    onTap: () {
                      Navigator.pop(context);
                      _navigateToContact();
                    },
                  ),
                  _DrawerMenuItem(
                    icon: Icons.local_shipping_outlined,
                    title: 'Theo Dõi Đơn Hàng',
                    subtitle: 'Kiểm tra trạng thái giao hàng',
                    onTap: () => Navigator.pop(context),
                  ),
                  _DrawerMenuItem(
                    icon: Icons.policy_outlined,
                    title: 'Chính Sách',
                    subtitle: 'Đổi trả & bảo hành',
                    onTap: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Footer
            Container(
              padding: const EdgeInsets.all(AppDesign.spacingLg),
              child: const Text(
                '© 2025 ${AppStrings.appName}',
                style: TextStyle(
                  fontSize: 12,
                  color: AppDesign.textLight,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    if (widget.customAppBar != null) {
      return widget.customAppBar!;
    }

    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: AppDesign.backgroundWhite,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      toolbarHeight: 64,
      leading: Builder(
        builder: (context) => IconButton(
          onPressed: () => Scaffold.of(context).openDrawer(),
          icon: const Icon(Icons.menu_rounded),
          style: IconButton.styleFrom(
            foregroundColor: AppDesign.primaryBlack,
          ),
        ),
      ),
      title: Text(
        widget.title ?? AppStrings.appName,
        style: const TextStyle(
          color: AppDesign.textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 20,
          letterSpacing: -0.5,
        ),
      ),
      actions: [
        // Search Button
        IconButton(
          icon: const Icon(Icons.search_rounded),
          onPressed: () {
            // Search will be implemented
          },
          style: IconButton.styleFrom(
            foregroundColor: AppDesign.primaryGray,
          ),
        ),

        // Cart Button with Badge
        Padding(
          padding: const EdgeInsets.only(right: AppDesign.spacingSm),
          child: Consumer<CartProvider>(
            builder: (context, cartProvider, child) {
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  IconButton(
                    icon: const Icon(Icons.shopping_bag_outlined),
                    onPressed: _navigateToCart,
                    style: IconButton.styleFrom(
                      foregroundColor: AppDesign.primaryGray,
                    ),
                  ),
                  if (cartProvider.itemCount > 0)
                    Positioned(
                      right: 4,
                      top: 4,
                      child: TweenAnimationBuilder<double>(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.elasticOut,
                        tween: Tween(begin: 0.0, end: 1.0),
                        builder: (context, value, child) {
                          return Transform.scale(
                            scale: value,
                            child: child,
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: const BoxDecoration(
                            color: AppDesign.primaryBlack,
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          child: Text(
                            '${cartProvider.itemCount > 99 ? '99+' : cartProvider.itemCount}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppDesign.textOnDark,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              height: 1.0,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildBottomNavBar() {
    return Container(
      margin: EdgeInsets.fromLTRB(
        AppDesign.spacingMd,
        0,
        AppDesign.spacingMd,
        MediaQuery.of(context).padding.bottom + AppDesign.spacingMd,
      ),
      height: 64,
      decoration: BoxDecoration(
        color: AppDesign.backgroundCard,
        borderRadius: BorderRadius.circular(AppDesign.radiusXl),
        boxShadow: AppDesign.navBarShadow,
        border: Border.all(
          color: AppDesign.borderGray.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDesign.radiusXl),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _NavItem(
              icon: Icons.home_outlined,
              activeIcon: Icons.home_rounded,
              label: AppStrings.home,
              index: 0,
              currentIndex: widget.currentIndex,
              onTap: () => widget.onNavItemTapped?.call(0),
            ),
            _NavItem(
              icon: Icons.grid_view_outlined,
              activeIcon: Icons.grid_view_rounded,
              label: AppStrings.products,
              index: 1,
              currentIndex: widget.currentIndex,
              onTap: () => widget.onNavItemTapped?.call(1),
            ),
            _NavItem(
              icon: Icons.favorite_outline_rounded,
              activeIcon: Icons.favorite_rounded,
              label: AppStrings.wishlist,
              index: 2,
              currentIndex: widget.currentIndex,
              onTap: () => widget.onNavItemTapped?.call(2),
            ),
            _NavItem(
              icon: Icons.notifications_outlined,
              activeIcon: Icons.notifications_rounded,
              label: AppStrings.notifications,
              index: 3,
              currentIndex: widget.currentIndex,
              onTap: () => widget.onNavItemTapped?.call(3),
            ),
            _NavItem(
              icon: Icons.person_outline_rounded,
              activeIcon: Icons.person_rounded,
              label: AppStrings.profile,
              index: 4,
              currentIndex: widget.currentIndex,
              onTap: () => widget.onNavItemTapped?.call(4),
            ),
          ],
        ),
      ),
    );
  }
}

// Navigation Item Widget
class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int index;
  final int currentIndex;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.index,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isSelected = currentIndex == index;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          height: double.infinity,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                padding: EdgeInsets.symmetric(
                  horizontal: isSelected ? 16 : 12,
                  vertical: isSelected ? 8 : 6,
                ),
                decoration: BoxDecoration(
                  color:
                      isSelected ? AppDesign.primaryBlack : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppDesign.radiusFull),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isSelected ? activeIcon : icon,
                      color: isSelected
                          ? AppDesign.textOnDark
                          : AppDesign.textSecondary,
                      size: 22,
                    ),
                    if (isSelected) ...[
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          label,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                          style: const TextStyle(
                            color: AppDesign.textOnDark,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Drawer Menu Item Widget
class _DrawerMenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _DrawerMenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDesign.spacingSm),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppDesign.radiusMd),
          child: Container(
            padding: const EdgeInsets.all(AppDesign.spacingMd),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppDesign.radiusMd),
              border: Border.all(
                color: AppDesign.borderGray.withValues(alpha: 0.5),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppDesign.primaryBlack.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(AppDesign.radiusSm),
                  ),
                  child: Icon(
                    icon,
                    color: AppDesign.primaryGray,
                    size: 22,
                  ),
                ),
                const SizedBox(width: AppDesign.spacingMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppDesign.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppDesign.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppDesign.lightGray,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
