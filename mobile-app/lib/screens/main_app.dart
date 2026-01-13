// main_app.dart - Cập nhật để hiển thị BottomNavBar cho tất cả 5 tab
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';
import '../providers/auth_provider.dart';
// import '../utils/constants.dart'; // Giữ lại nếu AppStrings được định nghĩa ở đây
import 'home_screen.dart';
import 'products_screen.dart';
import 'cart_screen.dart';
import 'wishlist_screen.dart';
import 'orders_screen.dart';
import 'profile_screen.dart';
import 'notifications_screen.dart';
import 'coupons_screen.dart';
import 'about_screen.dart'; // THÊM
import 'contact_screen.dart'; // THÊM
import '../widgets/user_layout.dart'; // Đã import AppDesign từ đây

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> with TickerProviderStateMixin {
  int _selectedIndex = 0;

  // Fixed: Chuyển sang static const (vì AppDesign.xxx là const) và xóa _primaryLightColor
  static const Color _primaryColor = AppDesign.primaryBlack;
  static const Color _errorColor = AppDesign.accentError;
  static const Color _successColor = AppDesign.accentSuccess;

  // Danh sách 5 màn hình chính tương ứng với 5 tab trong BottomNavBar
  Widget _getPage(int index) {
    switch (index) {
      case 0:
        return const HomeScreen();
      case 1:
        return const ProductsScreen();
      case 2:
        return const WishlistScreen();
      case 3:
        return const NotificationsScreen();
      case 4:
        return const ProfileScreen();
      default:
        return const HomeScreen();
    }
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final cartProvider = Provider.of<CartProvider>(context, listen: false);
        cartProvider.fetchCart();
      }
    });
  }

  void _onItemTapped(int index) {
    // Kiểm tra authentication cho các tab yêu cầu đăng nhập
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    if (index == 2 || index == 3 || index == 4) {
      // Wishlist, Notifications, Profile
      if (!authProvider.isAuthenticated) {
        if (index == 4) {
          // Profile - chuyển đến trang đăng nhập
          Navigator.pushNamed(context, '/login');
        } else {
          // Wishlist, Notifications - hiển thị thông báo yêu cầu đăng nhập
          _showLoginRequiredDialog(
              index == 2 ? 'để xem danh sách yêu thích' : 'để xem thông báo');
        }
        return;
      }
    }

    setState(() {
      _selectedIndex = index;
    });
  }

  void _navigateToCart() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const CartScreen()),
    );
  }

  void _navigateToOrders() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.isAuthenticated) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (context) => const OrdersScreen()),
      );
    } else {
      _showLoginRequiredDialog('để xem đơn hàng');
    }
  }

  void _navigateToCoupons() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.isAuthenticated) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (context) => const CouponsScreen()),
      );
    } else {
      _showLoginRequiredDialog('để xem mã giảm giá');
    }
  }

  // THÊM: Hàm điều hướng đến trang About
  void _navigateToAbout() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const AboutScreen()),
    );
  }

  // THÊM: Hàm điều hướng đến trang Contact
  void _navigateToContact() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const ContactScreen()),
    );
  }

  void _showLoginRequiredDialog(String action) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        // Fixed: Added const
        title: const Text('Yêu cầu đăng nhập'),
        content: Text('Bạn cần đăng nhập $action'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.pushNamed(context, '/login');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor, // Fixed: Sử dụng màu từ AppDesign
              foregroundColor: Colors.white,
            ),
            child: const Text('Đăng nhập'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return UserLayout(
      // Sử dụng IndexedStack để giữ state của các màn hình
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _getPage(0), // HomeScreen
          _getPage(1), // ProductsScreen
          _getPage(2), // WishlistScreen
          _getPage(3), // NotificationsScreen
          _getPage(4), // ProfileScreen
        ],
      ),
      currentIndex: _selectedIndex,
      onNavItemTapped: _onItemTapped,
      showAppBar: false, // Các màn hình con sẽ tự quản lý AppBar của mình
      drawer: _buildAppDrawer(),
    );
  }

  Widget _buildAppDrawer() {
    return Drawer(
      backgroundColor:
          AppDesign.backgroundWhite, // Fixed: Dùng màu từ AppDesign
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(
          right: Radius.circular(AppDesign.radiusLg),
        ),
      ),
      child: Consumer<AuthProvider>(
        builder: (context, authProvider, child) {
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              _buildDrawerHeader(authProvider),
              _buildDrawerSectionTitle('Mua sắm'),
              _buildDrawerItem(
                icon: Icons.home_rounded,
                title: 'Trang chủ',
                onTap: () {
                  Navigator.pop(context);
                  _onItemTapped(0);
                },
                isSelected: _selectedIndex == 0,
              ),
              _buildDrawerItem(
                icon: Icons.shopping_bag_rounded,
                title: 'Sản phẩm',
                onTap: () {
                  Navigator.pop(context);
                  _onItemTapped(1);
                },
                isSelected: _selectedIndex == 1,
              ),
              _buildDrawerItem(
                icon: Icons.shopping_cart_rounded,
                title: 'Giỏ hàng',
                trailing: Consumer<CartProvider>(
                  builder: (context, cartProvider, child) {
                    return cartProvider.itemCount > 0
                        ? CircleAvatar(
                            radius: 10,
                            backgroundColor:
                                _primaryColor, // Fixed: Dùng màu từ AppDesign
                            child: Text(
                              '${cartProvider.itemCount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          )
                        : const SizedBox.shrink();
                  },
                ),
                onTap: () {
                  Navigator.pop(context);
                  _navigateToCart();
                },
              ),
              _buildDrawerItem(
                icon: Icons.favorite_rounded,
                title: 'Yêu thích',
                onTap: () {
                  Navigator.pop(context);
                  _onItemTapped(2);
                },
                isSelected: _selectedIndex == 2,
              ),
              if (authProvider.isAuthenticated) ...[
                _buildDrawerItem(
                  icon: Icons.receipt_long_rounded,
                  title: 'Đơn hàng',
                  onTap: () {
                    Navigator.pop(context);
                    _navigateToOrders();
                  },
                ),
                _buildDrawerItem(
                  icon: Icons.notifications_rounded,
                  title: 'Thông báo',
                  trailing: Consumer<AuthProvider>(
                    builder: (context, authProvider, child) {
                      // Có thể thêm badge số thông báo chưa đọc ở đây
                      return const SizedBox.shrink();
                    },
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _onItemTapped(3);
                  },
                  isSelected: _selectedIndex == 3,
                ),
                _buildDrawerItem(
                  icon: Icons.local_offer_rounded,
                  title: 'Mã giảm giá',
                  onTap: () {
                    Navigator.pop(context);
                    _navigateToCoupons();
                  },
                ),
                const Divider(),
                _buildDrawerSectionTitle('Tài khoản'),
                _buildDrawerItem(
                  icon: Icons.person_rounded,
                  title: 'Thông tin cá nhân',
                  onTap: () {
                    Navigator.pop(context);
                    _onItemTapped(4);
                  },
                  isSelected: _selectedIndex == 4,
                ),
              ],

              // THÊM: Mục About và Contact
              const Divider(),
              _buildDrawerSectionTitle('Thông tin'),
              _buildDrawerItem(
                icon: Icons.info_outline_rounded,
                title: 'Về Chúng Tôi',
                onTap: () {
                  Navigator.pop(context);
                  _navigateToAbout();
                },
              ),
              _buildDrawerItem(
                icon: Icons.support_agent_rounded,
                title: 'Liên Hệ & Hỗ Trợ',
                onTap: () {
                  Navigator.pop(context);
                  _navigateToContact();
                },
              ),
              // KẾT THÚC THÊM MỤC

              const Divider(),
              if (authProvider.isAuthenticated)
                _buildDrawerItem(
                  icon: Icons.logout_rounded,
                  title: 'Đăng xuất',
                  onTap: () {
                    Navigator.pop(context);
                    _showLogoutDialog(authProvider);
                  },
                  textColor: _errorColor, // Fixed: Sử dụng màu từ AppDesign
                )
              else
                _buildDrawerItem(
                  icon: Icons.login_rounded,
                  title: 'Đăng nhập',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.pushNamed(context, '/login');
                  },
                  textColor: _primaryColor, // Fixed: Sử dụng màu từ AppDesign
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDrawerHeader(AuthProvider authProvider) {
    // Xóa height: 200 đi để tránh lỗi overflow
    return Container(
      width: double.infinity, // Đảm bảo background đen phủ kín chiều ngang
      decoration: const BoxDecoration(
        color: AppDesign.primaryBlack, 
      ),
      child: SafeArea(
        bottom: false, // Chỉ cần tránh status bar ở trên, không cần safe area ở dưới cho header
        child: Padding(
          padding: const EdgeInsets.all(AppDesign.spacingLg),
          child: Column(
            mainAxisSize: MainAxisSize.min, // Cực kỳ quan trọng: co giãn theo nội dung
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: authProvider.isAuthenticated
                    ? () => _onItemTapped(4)
                    : null,
                child: CircleAvatar(
                  radius: 30,
                  backgroundColor: AppDesign.primaryDark,
                  child: authProvider.isAuthenticated &&
                          authProvider.user != null
                      ? Text(
                          authProvider.user!.username
                              .substring(0, 1)
                              .toUpperCase(),
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppDesign.textOnDark,
                          ),
                        )
                      : const Icon(
                          Icons.person,
                          size: 30,
                          color: AppDesign.textOnDark,
                        ),
                ),
              ),
              const SizedBox(height: AppDesign.spacingMd),
              GestureDetector(
                onTap: authProvider.isAuthenticated
                    ? () => _onItemTapped(4)
                    : null,
                child: Text(
                  authProvider.isAuthenticated && authProvider.user != null
                      ? 'Xin chào, ${authProvider.user!.username}!'
                      : 'Xin chào, !',
                  style: const TextStyle(
                    color: AppDesign.textOnDark,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: AppDesign.spacingXs),
              Text(
                authProvider.isAuthenticated && authProvider.user != null
                    ? authProvider.user!.email
                    : 'Đăng nhập để trải nghiệm đầy đủ',
                style: TextStyle(
                  color: AppDesign.textOnDark.withValues(alpha: 0.7),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawerSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppDesign.spacingLg,
          AppDesign.spacingMd, AppDesign.spacingLg, AppDesign.spacingSm),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700, // Fixed: Dùng w700
          color: AppDesign.textLight, // Fixed: Dùng textLight
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Widget? trailing,
    Color? textColor,
    bool isSelected = false,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(
          horizontal: AppDesign.spacingSm, vertical: AppDesign.spacingXs),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppDesign.radiusSm),
        color: isSelected
            ? _primaryColor.withValues(alpha: 0.1)
            : null, // Fixed: Dùng primaryColor
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: isSelected
              ? _primaryColor // Fixed: Dùng primaryColor
              : textColor ?? AppDesign.textSecondary,
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isSelected
                ? _primaryColor // Fixed: Dùng primaryColor
                : textColor ?? AppDesign.textPrimary,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
        trailing: trailing,
        onTap: onTap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDesign.radiusSm),
        ),
      ),
    );
  }

  void _showLogoutDialog(AuthProvider authProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        // Fixed: Added const
        title: const Text('Đăng xuất'),
        content: const Text('Bạn có chắc chắn muốn đăng xuất không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              authProvider.logout();
              setState(() {
                _selectedIndex = 0; // Quay về trang chủ sau khi đăng xuất
              });
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Đã đăng xuất thành công'),
                    backgroundColor: _successColor, // Fixed: Dùng successColor
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _errorColor, // Fixed: Dùng errorColor
              foregroundColor: Colors.white,
            ),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
  }
}
