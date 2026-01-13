import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_sign_in/google_sign_in.dart'; // [FIX] Import cần thiết
import '../models/user.dart';
import '../services/api_service.dart';

class AuthProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  // [FIX] Khởi tạo GoogleSignIn instance
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  User? _user;
  bool _isLoading = true;
  String? _errorMessage;

  // Getters
  User? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAdmin => _user?.isAdmin ?? false;

  // Initialize auth state
  AuthProvider() {
    _initializeAuth();
  }

  // Initialize authentication from stored token
  Future<void> _initializeAuth() async {
    try {
      _isLoading = true;
      notifyListeners();

      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token != null) {
        _apiService.setAuthToken(token);
        await _fetchUserProfile();
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error initializing auth: $e');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Fetch user profile from API
  Future<void> _fetchUserProfile() async {
    try {
      final response = await _apiService.get('/auth/me');
      _user = User.fromJson(response).copyWith(
        token: (await SharedPreferences.getInstance()).getString('auth_token'),
      );
      _errorMessage = null;
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching user profile: $e');
      }
      await logout(); // Clear invalid token
    }
  }

  // Helper function để xử lý đăng nhập thành công từ bất kỳ nguồn nào (thường/google)
  Future<void> _handleSuccessfulLogin(
      Map<String, dynamic> response, String email) async {
    if (kDebugMode) {
      print('[AuthProvider] Login successful response: $response');
    }

    // Store token
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', response['token']);

    // Set API token
    _apiService.setAuthToken(response['token']);

    // Create user object với proper data mapping
    _user = User.fromJson({
      'id': response['userId'],
      'username': response['username'] ?? '',
      'email': response['email'] ?? email, // Lấy email từ input hoặc response
      'role': response['role'] ?? 'customer',
      'total_spent': _parseDouble(response['total_spent']),
      'is_vip': _parseBoolean(response['is_vip']),
      'token': response['token'],
    });

    _errorMessage = null;
  }

  // Login method để handle backend response đúng
  Future<bool> login(String email, String password) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final response = await _apiService.post('/auth/login', {
        'email': email,
        'password': password,
      });

      // Kiểm tra 2FA (tài khoản admin)
      if (response['requireTwoFactor'] == true) {
        _errorMessage = 'Tài khoản Admin yêu cầu xác thực hai lớp (2FA).';
        return false;
      }

      if (response['userId'] != null && response['token'] != null) {
        await _handleSuccessfulLogin(response, email);
        return true;
      } else {
        _errorMessage = response['message'] ?? 'Đăng nhập thất bại';
        return false;
      }
    } catch (e) {
      _errorMessage = e is ApiException ? e.message : 'Lỗi đăng nhập: $e';
      if (kDebugMode) {
        print('[AuthProvider] Login error: $e');
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // THÊM: Đăng nhập bằng Google
  Future<bool> loginGoogle() async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      // 1. Kích hoạt đăng nhập Google trên thiết bị
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        // Người dùng hủy hoặc đóng cửa sổ đăng nhập
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final String? idToken = googleAuth.idToken;

      if (idToken == null) {
        _errorMessage = 'Không nhận được token Google ID.';
        return false;
      }

      // 2. Gửi idToken đến Backend (endpoint /auth/google)
      final response = await _apiService.post('/auth/google', {
        'token': idToken,
      });

      // 3. Xử lý phản hồi từ Backend
      if (response['requireTwoFactor'] == true) {
        _errorMessage = 'Tài khoản Admin yêu cầu xác thực hai lớp (2FA).';
        return false;
      }

      if (response['userId'] != null && response['token'] != null) {
        await _handleSuccessfulLogin(
            response, response['email'] ?? googleUser.email);
        return true;
      } else {
        _errorMessage = response['message'] ?? 'Đăng nhập Google thất bại';
        return false;
      }
    } catch (e) {
      // Xử lý lỗi từ API hoặc thiết bị
      _errorMessage = e is ApiException
          ? e.message
          : 'Lỗi kết nối hoặc cấu hình Google Sign-In.';
      if (kDebugMode) {
        print('[AuthProvider] Google Login error: $e');
      }
      return false;
    } finally {
      // Đảm bảo đăng xuất khỏi tài khoản Google cục bộ sau khi hoàn thành
      // Nếu không, lần sau sẽ tự động đăng nhập lại
      await _googleSignIn.signOut();
      _isLoading = false;
      notifyListeners();
    }
  }

  // FIX: Register method để auto-login sau khi register
  Future<bool> register(String username, String email, String password) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      if (kDebugMode) {
        print('[AuthProvider] Attempting register: $username, $email');
      }

      final response = await _apiService.post('/auth/register', {
        'username': username,
        'email': email,
        'password': password,
        'role': 'customer',
      });

      if (kDebugMode) {
        print('[AuthProvider] Register response: $response');
      }

      // FIX: Handle register response - backend returns token immediately
      if (response['userId'] != null && response['token'] != null) {
        await _handleSuccessfulLogin(response, email);
        return true;
      } else {
        _errorMessage = response['message'] ?? 'Đăng ký thất bại';
        return false;
      }
    } catch (e) {
      _errorMessage = e is ApiException ? e.message : 'Lỗi đăng ký: $e';
      if (kDebugMode) {
        print('[AuthProvider] Register error: $e');
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Logout method (giữ nguyên)
  Future<void> logout() async {
    try {
      // Clear stored token
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('auth_token');

      // Clear API token and user data
      _apiService.clearAuthToken();
      _user = null;
      _errorMessage = null;

      notifyListeners();

      if (kDebugMode) {
        print('[AuthProvider] Logout completed');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error during logout: $e');
      }
    }
  }

  // Update user profile (giữ nguyên)
  Future<bool> updateProfile(Map<String, dynamic> userData) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final response = await _apiService.put('/users/profile', userData);

      if (response['success'] == true) {
        // Refresh user data
        await _fetchUserProfile();
        return true;
      } else {
        _errorMessage = response['message'] ?? 'Cập nhật thất bại';
        return false;
      }
    } catch (e) {
      _errorMessage = e is ApiException ? e.message : 'Lỗi cập nhật: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Change password (giữ nguyên)
  Future<bool> changePassword(
      String currentPassword, String newPassword) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final response = await _apiService.post('/auth/change-password', {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      });

      if (response['success'] == true) {
        return true;
      } else {
        _errorMessage = response['message'] ?? 'Đổi mật khẩu thất bại';
        return false;
      }
    } catch (e) {
      _errorMessage = e is ApiException ? e.message : 'Lỗi đổi mật khẩu: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Clear error message (giữ nguyên)
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Refresh user data (giữ nguyên)
  Future<void> refreshUser() async {
    if (_user != null) {
      await _fetchUserProfile();
    }
  }

  // THÊM: Helper methods để parse backend response
  double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      try {
        return double.parse(value);
      } catch (e) {
        return 0.0;
      }
    }
    return 0.0;
  }

  bool _parseBoolean(dynamic value) {
    if (value == null) return false;
    if (value is bool) return value;
    if (value is int) return value != 0;
    if (value is String) return value.toLowerCase() == 'true' || value == '1';
    return false;
  }
}
