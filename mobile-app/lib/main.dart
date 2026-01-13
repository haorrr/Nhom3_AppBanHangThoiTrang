import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/login_screen.dart';
import 'screens/main_app.dart';
import 'screens/product_detail_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/wishlist_screen.dart';
import 'screens/products_screen.dart';
import 'screens/checkout_screen.dart';
import 'screens/order_detail_screen.dart';
import 'screens/coupons_screen.dart';
import 'screens/orders_screen.dart';
// NEW ROUTES
import 'screens/about_screen.dart';
import 'screens/contact_screen.dart';

// Providers
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/order_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/coupon_provider.dart';
import 'providers/admin_provider.dart';
import 'utils/constants.dart';

// Admin screens
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/admin/manage_products_screen.dart';
import 'screens/admin/manage_categories_screen.dart';
import 'screens/admin/manage_orders_screen.dart';
import 'screens/admin/manage_users_screen.dart';
import 'screens/admin/manage_coupons_screen.dart';
import 'screens/admin/manage_posts_screen.dart';
import 'screens/admin/admin_statistics_screen.dart';

// THÊM: Widget MobileFrame (Giả định vẫn cần)
class MobileFrame extends StatelessWidget {
  final Widget child;

  const MobileFrame({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    if (size.width > 600) {
      return Scaffold(
        backgroundColor: Colors.grey[300],
        body: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: child,
          ),
        ),
      );
    }

    return child;
  }
}

// THÊM: Widget LoadingScreen (Giả định vẫn cần)
class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
            SizedBox(height: AppSpacing.lg),
            Text(
              'Thời Trang XYZ',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: AppSpacing.sm),
            Text(
              'Đang khởi tạo...',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void main() {
  runApp(const ShopApp());
}

class ShopApp extends StatelessWidget {
  const ShopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
        ChangeNotifierProvider(create: (_) => CouponProvider()),
        ChangeNotifierProvider(create: (_) => AdminProvider()),
      ],
      child: MaterialApp(
        title: 'Thời Trang XYZ',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primarySwatch: Colors.blue,
          primaryColor: AppColors.primary,
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.primary,
            brightness: Brightness.light,
          ),
          fontFamily: 'Roboto',

          // FIX: Prevent blue overlay issues
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          splashColor: Colors.transparent,

          appBarTheme: const AppBarTheme(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 2,
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              elevation: 2,
              splashFactory: NoSplash.splashFactory,
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.primary, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.error),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.error, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
          ),
          bottomNavigationBarTheme: const BottomNavigationBarThemeData(
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.white,
            selectedItemColor: AppColors.primary,
            unselectedItemColor: AppColors.textSecondary,
            elevation: 8,
          ),
        ),
        initialRoute: '/',
        routes: {
          '/': (context) => Consumer<AuthProvider>(
                builder: (context, authProvider, child) {
                  final user = authProvider.user;
                  final isAuthenticated = authProvider.isAuthenticated;
                  final isAdmin = user?.role == 'admin';

                  // CẬP NHẬT LOGIC TẠI ĐÂY:
                  // 1. Nếu đang tải -> LoadingScreen
                  // 2. Nếu là Admin -> AdminDashboardScreen
                  // 3. Các trường hợp còn lại (User thường HOẶC Chưa đăng nhập) -> MainApp
                  final Widget content = authProvider.isLoading
                      ? const LoadingScreen()
                      : (isAuthenticated && isAdmin)
                          ? const AdminDashboardScreen()
                          : const MainApp(); 

                  return MobileFrame(
                    child: content,
                  );
                },
              ),
          '/login': (context) => const LoginScreen(),
          '/products': (context) => const ProductsScreen(),
          '/cart': (context) => const CartScreen(),
          '/wishlist': (context) => const WishlistScreen(),
        },
        onGenerateRoute: (settings) {
          switch (settings.name) {
            case '/product-detail':
              final args = settings.arguments;

              if (args is int) {
                return MaterialPageRoute(
                  builder: (context) => ProductDetailScreen(productId: args),
                );
              } else if (args is Map<String, dynamic>) {
                return MaterialPageRoute(
                  builder: (context) => ProductDetailScreen(
                    productId: args['productId'] as int,
                    product: args['product'],
                  ),
                );
              }

              return MaterialPageRoute(
                builder: (context) => const Scaffold(
                  body: Center(child: Text('Invalid product ID')),
                ),
              );

          
            case '/order-detail':
              final args = settings.arguments;

              if (args is int) {
                return MaterialPageRoute(
                  builder: (context) => OrderDetailScreen(orderId: args),
                );
              }

              return MaterialPageRoute(
                builder: (context) => const Scaffold(
                  body: Center(child: Text('Invalid order ID')),
                ),
              );

            case '/coupons':
              return MaterialPageRoute(
                builder: (context) => const CouponsScreen(),
              );

            case '/orders':
              return MaterialPageRoute(
                builder: (context) => const OrdersScreen(),
              );

            case '/checkout':
              return MaterialPageRoute(
                builder: (context) => const CheckoutScreen(),
              );

            case '/about':
              return MaterialPageRoute(
                builder: (context) => const AboutScreen(),
              );

            case '/contact':
              return MaterialPageRoute(
                builder: (context) => const ContactScreen(),
              );

            // ==================== ADMIN ROUTES ====================
            case '/admin':
              return MaterialPageRoute(
                builder: (context) => const AdminDashboardScreen(),
                settings: const RouteSettings(name: '/admin'),
              );

            case '/admin/products':
              return MaterialPageRoute(
                builder: (context) => const ManageProductsScreen(),
                settings: const RouteSettings(name: '/admin/products'),
              );

            case '/admin/categories':
              return MaterialPageRoute(
                builder: (context) => const ManageCategoriesScreen(),
                settings: const RouteSettings(name: '/admin/categories'),
              );

            case '/admin/orders':
              return MaterialPageRoute(
                builder: (context) => const ManageOrdersScreen(),
                settings: const RouteSettings(name: '/admin/orders'),
              );

            case '/admin/users':
              return MaterialPageRoute(
                builder: (context) => const ManageUsersScreen(),
                settings: const RouteSettings(name: '/admin/users'),
              );

            case '/admin/coupons':
              return MaterialPageRoute(
                builder: (context) => const ManageCouponsScreen(),
                settings: const RouteSettings(name: '/admin/coupons'),
              );

            case '/admin/posts':
              return MaterialPageRoute(
                builder: (context) => const ManagePostsScreen(),
                settings: const RouteSettings(name: '/admin/posts'),
              );

            case '/admin/statistics':
              return MaterialPageRoute(
                builder: (context) => const AdminStatisticsScreen(),
                settings: const RouteSettings(name: '/admin/statistics'),
              );

            default:
              return MaterialPageRoute(
                builder: (context) => const Scaffold(
                  body: Center(child: Text('Page not found')),
                ),
              );
          }
        },
      ),
    );
  }
}