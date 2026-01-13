import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'; // Cần import để dùng kIsWeb

class AppColors {
  static const primary = Color(0xFF111827);
  static const primaryLight = Color(0xFF374151);
  static const primaryDark = Color(0xFF030712);
  static const secondary = Color(0xFF4B5563);
  static const success = Color(0xFF10B981);
  static const error = Color(0xFFEF4444);
  static const warning = Color(0xFFF59E0B);
  static const info = Color(0xFF6B7280);
  static const textPrimary = Color(0xFF111827);
  static const textSecondary = Color(0xFF6B7280);
  static const textLight = Color(0xFF9CA3AF);
  static const background = Color(0xFFFFFFFF);
  static const backgroundGray = Color(0xFFF9FAFB);
  static const backgroundDark = Color(0xFF1F2937);
  static const border = Color(0xFFE5E7EB);
  static const borderLight = Color(0xFFF3F4F6);
}

class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;
}

class AppFontSizes {
  static const double xs = 12.0;
  static const double sm = 14.0;
  static const double md = 16.0;
  static const double lg = 18.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double title = 28.0;
}

class ApiConstants {
  // QUAN TRỌNG: Cấu hình IP cho các môi trường khác nhau
  // - Web: localhost
  // - Android Emulator: 10.0.2.2
  // - Real Device: Dùng IP thật của máy tính trong cùng mạng WiFi

  // Thay đổi IP này khi chạy trên thiết bị thật
  static const String _localIp = '192.168.1.148'; // IP máy tính của bạn (kiểm tra bằng ipconfig)
  static const String _port = '5000';

  // Tự động chọn URL dựa trên nền tảng
  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost:$_port/api';
    } else {
      // Sử dụng IP thật cho thiết bị thật
      // Nếu muốn dùng emulator, đổi _localIp thành '10.0.2.2'
      return 'http://$_localIp:$_port/api';
    }
  }

  static String get staticBaseUrl {
    if (kIsWeb) {
      return 'http://localhost:$_port';
    } else {
      return 'http://$_localIp:$_port';
    }
  }

  // Endpoints
  static const String auth = '/auth';
  static const String products = '/products';
  static const String categories = '/categories';
  static const String cart = '/cart';
  static const String orders = '/orders';
  static const String wishlist = '/wishlist';
  static const String reviews = '/reviews';
  static const String users = '/users';
  static const String upload = '/upload';

  static const Map<String, String> headers = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  static const String uploadsPath = '/uploads';
  static const String placeholderImage =
      'https://via.placeholder.com/300x200?text=Sản+phẩm';

  // --- HÀM QUAN TRỌNG: Sửa link ảnh ---
  static String getImageUrl(String? imagePath) {
    if (imagePath == null || imagePath.isEmpty) {
      return placeholderImage;
    }

    String finalUrl = imagePath;

    // 1. Xử lý đường dẫn tương đối
    if (!finalUrl.startsWith('http')) {
      // Loại bỏ dấu / ở đầu nếu có
      if (finalUrl.startsWith('/')) {
        finalUrl = finalUrl.substring(1);
      }
      
      // Nếu chưa có prefix uploads/ thì thêm vào (tùy backend trả về)
      // Giả sử backend trả về "uploads/abc.jpg" hoặc "abc.jpg"
      if (!finalUrl.startsWith('uploads/')) {
         finalUrl = 'uploads/$finalUrl';
      }
      
      finalUrl = '$staticBaseUrl/$finalUrl';
    }

    // 2. Sửa lỗi localhost khi chạy trên Mobile
    if (!kIsWeb) {
      if (finalUrl.contains('localhost')) {
        finalUrl = finalUrl.replaceFirst('localhost', _localIp);
      }
      if (finalUrl.contains('127.0.0.1')) {
        finalUrl = finalUrl.replaceFirst('127.0.0.1', _localIp);
      }
    }

    return finalUrl;
  }

  static List<String> getImageUrls(List<String> imagePaths) {
    return imagePaths.map((path) => getImageUrl(path)).toList();
  }
}

class AppStrings {
  static const String appName = 'Thời Trang XYZ';
  static const String home = 'Trang chủ';
  static const String products = 'Sản phẩm';
  static const String cart = 'Giỏ hàng';
  static const String wishlist = 'Yêu thích';
  static const String profile = 'Tài khoản';
  static const String orders = 'Đơn hàng';
  static const String notifications = 'Thông báo';
  static const String login = 'Đăng nhập';
  static const String register = 'Đăng ký';
  static const String logout = 'Đăng xuất';
  static const String forgotPassword = 'Quên mật khẩu';
  static const String search = 'Tìm kiếm sản phẩm...';
  static const String addToCart = 'Thêm vào giỏ';
  static const String buyNow = 'Mua ngay';
  static const String viewDetail = 'Xem chi tiết';
  static const String loading = 'Đang tải...';
  static const String error = 'Có lỗi xảy ra';
  static const String success = 'Thành công';
  static const String retry = 'Thử lại';
  static const String cancel = 'Hủy';
  static const String confirm = 'Xác nhận';
  static const String close = 'Đóng';
  static const String save = 'Lưu';
  static const String delete = 'Xóa';
  static const String edit = 'Sửa';
  static const String add = 'Thêm';
  static const String update = 'Cập nhật';
  static const String refresh = 'Làm mới';
  static const String outOfStock = 'Hết hàng';
  static const String inStock = 'Còn hàng';
  static const String lowStock = 'Còn ít hàng';
  static const String newProduct = 'Sản phẩm mới';
  static const String saleProduct = 'Đang giảm giá';
  static const String hotProduct = 'Bán chạy';
  static const String currency = 'VNĐ';
  static const String noProducts = 'Chưa có sản phẩm nào';
  static const String noSearchResults = 'Không tìm thấy sản phẩm nào';
  static const String networkError = 'Lỗi kết nối mạng';
  static const String serverError = 'Lỗi máy chủ';
  static const String unknownError = 'Có lỗi xảy ra';
  static const String addedToCart = 'Đã thêm vào giỏ hàng';
  static const String removedFromCart = 'Đã xóa khỏi giỏ hàng';
  static const String cartEmpty = 'Giỏ hàng trống';
  static const String fieldRequired = 'Trường này là bắt buộc';
  static const String invalidEmail = 'Email không hợp lệ';
  static const String passwordTooShort = 'Mật khẩu quá ngắn';
  static const String passwordMismatch = 'Mật khẩu không khớp';
}

class AppImages {
  static const String logoPath = 'assets/images/logo.png';
  static const String placeholderProduct =
      'https://via.placeholder.com/300x200?text=Sản+phẩm';
  static const String placeholderAvatar =
      'https://via.placeholder.com/100x100?text=Avatar';
  static const String placeholderUser =
      'https://via.placeholder.com/50x50?text=U';
  static const String noImage =
      'https://via.placeholder.com/300x200?text=Không+có+hình';
}

class AppDurations {
  static const Duration short = Duration(milliseconds: 200);
  static const Duration medium = Duration(milliseconds: 300);
  static const Duration long = Duration(milliseconds: 500);
  static const Duration veryLong = Duration(milliseconds: 800);
}

class AppConfig {
  static const int searchDebounceMs = 800;
  static const int requestTimeoutSeconds = 30;
  static const int maxImageSizeMB = 5;
  static const int itemsPerPage = 20;
  static const int maxCartItems = 99;
  static const bool showDebugInfo = true;
  static const bool mockApiCalls = false;
}