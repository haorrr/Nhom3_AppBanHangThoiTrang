import 'package:flutter/foundation.dart' hide Category;
import '../models/admin_models.dart';
import '../models/category.dart';
import '../services/api_service.dart';

/// AdminProvider - State management cho Admin Dashboard
/// Quản lý: Products, Categories, Orders, Users, Coupons, Posts, Statistics
class AdminProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();

  // ==================== PRODUCTS STATE ====================
  List<AdminProduct> _products = [];
  List<AdminProduct> _outOfStockProducts = [];
  bool _isLoadingProducts = false;
  String? _productsError;

  // Categories state
  List<Category> _categories = [];
  bool _isLoadingCategories = false;
  String? _categoriesError;

  // Dashboard stats
  DashboardStats _stats = DashboardStats.empty();

  // Filters & Search
  String _searchQuery = '';
  String _filterStatus = 'all';
  String _sortBy = 'name';
  int? _selectedCategoryId;

  // ==================== ORDERS STATE ====================
  List<AdminOrder> _orders = [];
  AdminOrder? _selectedOrder;
  bool _isLoadingOrders = false;
  String _orderSearchQuery = '';
  String _orderStatusFilter = 'all';

  // ==================== USERS STATE ====================
  List<AdminUser> _users = [];
  bool _isLoadingUsers = false;
  String _userSearchQuery = '';
  String _userRoleFilter = 'all';
  String _userStatusFilter = 'all';

  // ==================== COUPONS STATE ====================
  List<AdminCoupon> _coupons = [];
  bool _isLoadingCoupons = false;
  String _couponSearchQuery = '';
  String _couponTypeFilter = 'all';
  String _couponStatusFilter = 'all';

  // ==================== POSTS STATE ====================
  List<AdminPost> _posts = [];
  AdminPost? _selectedPost;
  List<PostComment> _comments = [];
  bool _isLoadingPosts = false;
  bool _isLoadingComments = false;
  String _postSearchQuery = '';

  // ==================== PRODUCTS GETTERS ====================
  List<AdminProduct> get products => _products;
  List<AdminProduct> get outOfStockProducts => _outOfStockProducts;
  bool get isLoadingProducts => _isLoadingProducts;
  String? get productsError => _productsError;
  List<Category> get categories => _categories;
  bool get isLoadingCategories => _isLoadingCategories;
  String? get categoriesError => _categoriesError;
  DashboardStats get stats => _stats;
  String get searchQuery => _searchQuery;
  String get filterStatus => _filterStatus;
  String get sortBy => _sortBy;
  int? get selectedCategoryId => _selectedCategoryId;

  List<AdminProduct> get allProducts {
    final combined = <AdminProduct>[..._products];
    for (final product in _outOfStockProducts) {
      if (!combined.any((p) => p.id == product.id)) {
        combined.add(product);
      }
    }
    return combined;
  }

  List<AdminProduct> get filteredProducts {
    var result = allProducts;

    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      result = result.where((p) {
        return p.name.toLowerCase().contains(query) ||
            (p.description?.toLowerCase().contains(query) ?? false) ||
            (p.categoryName?.toLowerCase().contains(query) ?? false) ||
            (p.brand?.toLowerCase().contains(query) ?? false);
      }).toList();
    }

    if (_selectedCategoryId != null) {
      result =
          result.where((p) => p.categoryId == _selectedCategoryId).toList();
    }

    switch (_filterStatus) {
      case 'in-stock':
        result = result.where((p) => p.stock > 10).toList();
        break;
      case 'low-stock':
        result = result.where((p) => p.stock > 0 && p.stock <= 10).toList();
        break;
      case 'out-of-stock':
        result = result.where((p) => p.stock <= 0).toList();
        break;
    }

    switch (_sortBy) {
      case 'name':
        result.sort((a, b) => a.name.compareTo(b.name));
        break;
      case 'price':
        result.sort((a, b) => a.effectivePrice.compareTo(b.effectivePrice));
        break;
      case 'stock':
        result.sort((a, b) => a.stock.compareTo(b.stock));
        break;
      case 'created':
        result.sort((a, b) {
          final aDate = a.createdAt ?? DateTime(2000);
          final bDate = b.createdAt ?? DateTime(2000);
          return bDate.compareTo(aDate);
        });
        break;
    }

    return result;
  }

  // ==================== ORDERS GETTERS ====================
  List<AdminOrder> get orders => _orders;
  AdminOrder? get selectedOrder => _selectedOrder;
  bool get isLoadingOrders => _isLoadingOrders;
  String get orderSearchQuery => _orderSearchQuery;
  String get orderStatusFilter => _orderStatusFilter;

  List<AdminOrder> get filteredOrders {
    List<AdminOrder> result = List.from(_orders);

    if (_orderSearchQuery.isNotEmpty) {
      final query = _orderSearchQuery.toLowerCase();
      result = result
          .where((o) =>
              o.id.toString().contains(query) ||
              o.email.toLowerCase().contains(query) ||
              o.phone.contains(_orderSearchQuery))
          .toList();
    }

    if (_orderStatusFilter != 'all') {
      result = result.where((o) => o.status == _orderStatusFilter).toList();
    }

    return result;
  }

  // ==================== USERS GETTERS ====================
  List<AdminUser> get users => _users;
  bool get isLoadingUsers => _isLoadingUsers;
  String get userSearchQuery => _userSearchQuery;
  String get userRoleFilter => _userRoleFilter;
  String get userStatusFilter => _userStatusFilter;

  List<AdminUser> get filteredUsers {
    List<AdminUser> result = List.from(_users);

    if (_userSearchQuery.isNotEmpty) {
      final query = _userSearchQuery.toLowerCase();
      result = result
          .where((u) =>
              u.username.toLowerCase().contains(query) ||
              u.email.toLowerCase().contains(query))
          .toList();
    }

    if (_userRoleFilter != 'all') {
      result = result.where((u) => u.role == _userRoleFilter).toList();
    }

    if (_userStatusFilter != 'all') {
      switch (_userStatusFilter) {
        case 'active':
          result = result.where((u) => !u.isLocked).toList();
          break;
        case 'locked':
          result = result.where((u) => u.isLocked).toList();
          break;
        case 'vip':
          result = result.where((u) => u.isVip).toList();
          break;
      }
    }

    return result;
  }

  // ==================== COUPONS GETTERS ====================
  List<AdminCoupon> get coupons => _coupons;
  bool get isLoadingCoupons => _isLoadingCoupons;
  String get couponSearchQuery => _couponSearchQuery;
  String get couponTypeFilter => _couponTypeFilter;
  String get couponStatusFilter => _couponStatusFilter;

  List<AdminCoupon> get filteredCoupons {
    List<AdminCoupon> result = List.from(_coupons);

    if (_couponSearchQuery.isNotEmpty) {
      final query = _couponSearchQuery.toLowerCase();
      result =
          result.where((c) => c.code.toLowerCase().contains(query)).toList();
    }

    if (_couponTypeFilter != 'all') {
      result =
          result.where((c) => c.discountType == _couponTypeFilter).toList();
    }

    if (_couponStatusFilter != 'all') {
      switch (_couponStatusFilter) {
        case 'active':
          result = result.where((c) => c.isActive && !c.isExpired).toList();
          break;
        case 'inactive':
          result = result.where((c) => !c.isActive).toList();
          break;
        case 'expired':
          result = result.where((c) => c.isExpired).toList();
          break;
      }
    }

    return result;
  }

  // ==================== POSTS GETTERS ====================
  List<AdminPost> get posts => _posts;
  AdminPost? get selectedPost => _selectedPost;
  List<PostComment> get comments => _comments;
  bool get isLoadingPosts => _isLoadingPosts;
  bool get isLoadingComments => _isLoadingComments;
  String get postSearchQuery => _postSearchQuery;

  List<AdminPost> get filteredPosts {
    if (_postSearchQuery.isEmpty) return _posts;
    final query = _postSearchQuery.toLowerCase();
    return _posts
        .where((p) =>
            p.title.toLowerCase().contains(query) ||
            p.content.toLowerCase().contains(query))
        .toList();
  }

  // ==================== STATISTICS GETTERS ====================
  int get totalOrders => _orders.length;
  int get pendingOrders => _orders.where((o) => o.status == 'pending').length;
  int get processingOrders =>
      _orders.where((o) => o.status == 'processing').length;
  int get shippedOrders => _orders.where((o) => o.status == 'shipped').length;
  int get deliveredOrders =>
      _orders.where((o) => o.status == 'delivered').length;
  int get cancelledOrders =>
      _orders.where((o) => o.status == 'cancelled').length;

  double get totalRevenue => _orders
      .where((o) => o.status != 'cancelled')
      .fold(0.0, (sum, o) => sum + o.total);

  int get totalUsers => _users.length;
  int get activeUsers => _users.where((u) => !u.isLocked).length;
  int get lockedUsers => _users.where((u) => u.isLocked).length;
  int get vipUsers => _users.where((u) => u.isVip).length;
  int get adminUsers => _users.where((u) => u.role == 'admin').length;

  int get activeCoupons =>
      _coupons.where((c) => c.isActive && !c.isExpired).length;
  int get expiredCoupons => _coupons.where((c) => c.isExpired).length;

  int get totalPosts => _posts.length;

  // ==================== PRODUCTS METHODS ====================

  Future<void> fetchAllProducts() async {
    _isLoadingProducts = true;
    _productsError = null;
    notifyListeners();

    try {
      final productsResponse = await _apiService.get('/products');
      final outOfStockResponse =
          await _apiService.get('/products/out-of-stock');

      if (productsResponse['products'] != null) {
        _products = (productsResponse['products'] as List)
            .map((e) => AdminProduct.fromJson(e as Map<String, dynamic>))
            .toList();
      }

      if (outOfStockResponse['products'] != null) {
        _outOfStockProducts = (outOfStockResponse['products'] as List)
            .map((e) => AdminProduct.fromJson(e as Map<String, dynamic>))
            .toList();
      }

      _calculateStats();
    } catch (e) {
      _productsError = 'Lỗi khi tải sản phẩm: $e';
      debugPrint('[AdminProvider] Error fetching products: $e');
    } finally {
      _isLoadingProducts = false;
      notifyListeners();
    }
  }

  Future<bool> createProduct(Map<String, dynamic> data) async {
    try {
      // FIX: Đặt lại lỗi trước khi gọi API
      _productsError = null;
      await _apiService.post('/products', data);
      await fetchAllProducts();
      return true;
    } catch (e) {
      // FIX: Lưu lỗi để có thể hiển thị trong UI
      _productsError = e.toString();
      debugPrint('Error creating product: $e');
      return false;
    }
  }

  Future<bool> updateProduct(int productId, Map<String, dynamic> data) async {
    try {
      _productsError = null;
      await _apiService.put('/products/$productId', data);
      await fetchAllProducts();
      return true;
    } catch (e) {
      _productsError = e.toString();
      debugPrint('Error updating product: $e');
      return false;
    }
  }

  Future<bool> deleteProduct(int productId) async {
    try {
      await _apiService.delete('/products/$productId');
      _products.removeWhere((p) => p.id == productId);
      _outOfStockProducts.removeWhere((p) => p.id == productId);
      _calculateStats();
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error deleting product: $e');
      return false;
    }
  }

  Future<bool> updateStock(int productId, int quantity) async {
    try {
      await _apiService
          .put('/products/$productId/stock', {'quantity': quantity});
      await fetchAllProducts();
      return true;
    } catch (e) {
      debugPrint('Error updating stock: $e');
      return false;
    }
  }

  // ==================== CATEGORIES METHODS ====================

  Future<void> fetchCategories() async {
    _isLoadingCategories = true;
    _categoriesError = null;
    notifyListeners();

    try {
      final response = await _apiService.get('/categories');
      if (response['categories'] != null) {
        _categories = (response['categories'] as List)
            .map((e) => Category.fromJson(e as Map<String, dynamic>))
            .toList();
      } else if (response is List) {
        _categories = (response as List)
            .map((e) => Category.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      _categoriesError = 'Lỗi khi tải danh mục: $e';
      debugPrint('[AdminProvider] Error fetching categories: $e');
    } finally {
      _isLoadingCategories = false;
      notifyListeners();
    }
  }

  /// Khắc phục lỗi: Chấp nhận String hoặc Map<String, dynamic> làm đầu vào
  Future<bool> createCategory(dynamic data) async {
    Map<String, dynamic> categoryData;
    if (data is String) {
      categoryData = {'name': data};
    } else if (data is Map<String, dynamic>) {
      categoryData = data;
    } else {
      debugPrint('Error creating category: Invalid data type');
      return false;
    }

    try {
      await _apiService.post('/categories', categoryData);
      await fetchCategories();
      return true;
    } catch (e) {
      debugPrint('Error creating category: $e');
      return false;
    }
  }

  /// Khắc phục lỗi: Chấp nhận String hoặc Map<String, dynamic> làm đầu vào
  Future<bool> updateCategory(int categoryId, dynamic data) async {
    Map<String, dynamic> categoryData;
    if (data is String) {
      categoryData = {'name': data};
    } else if (data is Map<String, dynamic>) {
      categoryData = data;
    } else {
      debugPrint('Error updating category: Invalid data type');
      return false;
    }

    try {
      await _apiService.put('/categories/$categoryId', categoryData);
      await fetchCategories();
      return true;
    } catch (e) {
      debugPrint('Error updating category: $e');
      return false;
    }
  }

  Future<bool> deleteCategory(int categoryId) async {
    try {
      await _apiService.delete('/categories/$categoryId');
      _categories.removeWhere((c) => c.id == categoryId);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error deleting category: $e');
      return false;
    }
  }

  // ==================== ORDERS METHODS ====================

  Future<void> fetchOrders() async {
    _isLoadingOrders = true;
    notifyListeners();

    try {
      final response = await _apiService.get('/orders');
      List<dynamic> ordersData = [];

      if (response['orders'] is List) {
        ordersData = response['orders'] as List;
      } else if (response is List) {
        ordersData = response as List;
      }

      _orders = ordersData.map((e) {
        try {
          return AdminOrder.fromJson(e as Map<String, dynamic>);
        } catch (parseError) {
          debugPrint(
              '[AdminProvider] Order Parse Error: $parseError on data $e');
          rethrow;
        }
      }).toList();
    } catch (e) {
      debugPrint('[AdminProvider] Error fetching orders: $e');
    } finally {
      _isLoadingOrders = false;
      notifyListeners();
    }
  }

  Future<AdminOrder?> fetchOrderDetail(int orderId) async {
    try {
      final response = await _apiService.get('/orders/$orderId');
      if (response['order'] != null) {
        _selectedOrder =
            AdminOrder.fromJson(response['order'] as Map<String, dynamic>);
      } else {
        _selectedOrder = AdminOrder.fromJson(response);
      }
      notifyListeners();
      return _selectedOrder;
    } catch (e) {
      debugPrint('Error fetching order detail: $e');
      return null;
    }
  }

  Future<bool> updateOrderStatus(int orderId, String status) async {
    try {
      await _apiService.put('/orders/$orderId/status', {'status': status});
      final index = _orders.indexWhere((o) => o.id == orderId);
      if (index != -1) {
        _orders[index] = _orders[index].copyWith(status: status);
        notifyListeners();
      }
      return true;
    } catch (e) {
      debugPrint('Error updating order status: $e');
      return false;
    }
  }

  Future<bool> updateTrackingOrder(int orderId, String trackingOrder) async {
    try {
      await _apiService.put(
          '/orders/$orderId/tracking-order', {'trackingOrder': trackingOrder});
      final index = _orders.indexWhere((o) => o.id == orderId);
      if (index != -1) {
        _orders[index] = _orders[index].copyWith(trackingOrder: trackingOrder);
        notifyListeners();
      }
      return true;
    } catch (e) {
      debugPrint('Error updating tracking order: $e');
      return false;
    }
  }

  Future<bool> deleteOrder(int orderId) async {
    try {
      await _apiService.delete('/orders/$orderId');
      _orders.removeWhere((o) => o.id == orderId);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error deleting order: $e');
      return false;
    }
  }

  // ==================== USERS METHODS ====================

  Future<void> fetchUsers() async {
    _isLoadingUsers = true;
    notifyListeners();

    try {
      final response = await _apiService.get('/users');
      List<dynamic> usersData = [];

      if (response['users'] is List) {
        usersData = response['users'] as List;
      } else if (response is List) {
        usersData = response as List;
      }

      _users = usersData.map((e) {
        try {
          return AdminUser.fromJson(e as Map<String, dynamic>);
        } catch (parseError) {
          debugPrint(
              '[AdminProvider] User Parse Error: $parseError on data $e');
          rethrow;
        }
      }).toList();
    } catch (e) {
      debugPrint('[AdminProvider] Error fetching users: $e');
    } finally {
      _isLoadingUsers = false;
      notifyListeners();
    }
  }

  Future<bool> updateUser(int userId, Map<String, dynamic> data) async {
    try {
      await _apiService.put('/users/$userId', data);
      await fetchUsers();
      return true;
    } catch (e) {
      debugPrint('Error updating user: $e');
      return false;
    }
  }

  Future<bool> lockUser(int userId, int days) async {
    try {
      await _apiService.put('/users/$userId/lock', {'days': days});
      await fetchUsers();
      return true;
    } catch (e) {
      debugPrint('Error locking user: $e');
      return false;
    }
  }

  Future<bool> unlockUser(int userId) async {
    try {
      await _apiService.put('/users/$userId/unlock', {});
      await fetchUsers();
      return true;
    } catch (e) {
      debugPrint('Error unlocking user: $e');
      return false;
    }
  }

  Future<bool> deleteUser(int userId) async {
    try {
      await _apiService.delete('/users/$userId');
      _users.removeWhere((u) => u.id == userId);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error deleting user: $e');
      return false;
    }
  }

  // ==================== COUPONS METHODS ====================

  Future<void> fetchCoupons() async {
    _isLoadingCoupons = true;
    notifyListeners();

    try {
      final response = await _apiService.get('/coupons');
      List<dynamic> couponsData = [];

      if (response['coupons'] is List) {
        couponsData = response['coupons'] as List;
      } else if (response is List) {
        couponsData = response as List;
      }

      _coupons = couponsData
          .map((e) => AdminCoupon.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Error fetching coupons: $e');
    } finally {
      _isLoadingCoupons = false;
      notifyListeners();
    }
  }

  Future<bool> createCoupon(Map<String, dynamic> data) async {
    try {
      await _apiService.post('/coupons', data);
      await fetchCoupons();
      return true;
    } catch (e) {
      debugPrint('Error creating coupon: $e');
      return false;
    }
  }

  Future<bool> updateCoupon(int couponId, Map<String, dynamic> data) async {
    try {
      await _apiService.put('/coupons/$couponId', data);
      await fetchCoupons();
      return true;
    } catch (e) {
      debugPrint('Error updating coupon: $e');
      return false;
    }
  }

  Future<bool> deleteCoupon(int couponId) async {
    try {
      await _apiService.delete('/coupons/$couponId');
      _coupons.removeWhere((c) => c.id == couponId);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error deleting coupon: $e');
      return false;
    }
  }

  // ==================== POSTS METHODS ====================

  Future<void> fetchPosts() async {
    _isLoadingPosts = true;
    notifyListeners();

    try {
      final response = await _apiService.get('/posts');
      List<dynamic> postsData = [];

      if (response['posts'] is List) {
        postsData = response['posts'] as List;
      } else if (response is List) {
        postsData = response as List;
      }

      _posts = postsData
          .map((e) => AdminPost.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Error fetching posts: $e');
    } finally {
      _isLoadingPosts = false;
      notifyListeners();
    }
  }

  Future<void> fetchComments(int postId) async {
    _isLoadingComments = true;
    notifyListeners();

    try {
      final response = await _apiService.get('/posts/$postId/comments');
      List<dynamic> commentsData = [];

      if (response['comments'] is List) {
        commentsData = response['comments'] as List;
      } else if (response is List) {
        commentsData = response as List;
      }

      _comments = commentsData
          .map((e) => PostComment.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Error fetching comments: $e');
    } finally {
      _isLoadingComments = false;
      notifyListeners();
    }
  }

  Future<bool> createPost(Map<String, dynamic> data) async {
    try {
      await _apiService.post('/posts', data);
      await fetchPosts();
      return true;
    } catch (e) {
      debugPrint('Error creating post: $e');
      return false;
    }
  }

  Future<bool> updatePost(int postId, Map<String, dynamic> data) async {
    try {
      await _apiService.put('/posts/$postId', data);
      await fetchPosts();
      return true;
    } catch (e) {
      debugPrint('Error updating post: $e');
      return false;
    }
  }

  Future<bool> deletePost(int postId) async {
    try {
      await _apiService.delete('/posts/$postId');
      _posts.removeWhere((p) => p.id == postId);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error deleting post: $e');
      return false;
    }
  }

  Future<bool> addReply(int postId, int commentId, String content) async {
    try {
      await _apiService.post(
          '/posts/$postId/comments/$commentId/reply', {'content': content});
      await fetchComments(postId);
      return true;
    } catch (e) {
      debugPrint('Error adding reply: $e');
      return false;
    }
  }

  Future<bool> deleteComment(int postId, int commentId) async {
    try {
      await _apiService.delete('/posts/$postId/comments/$commentId');
      await fetchComments(postId);
      return true;
    } catch (e) {
      debugPrint('Error deleting comment: $e');
      return false;
    }
  }

  // ==================== STATISTICS METHODS ====================

  /// Lấy thống kê dashboard từ API /api/stats/dashboard
  Future<Map<String, dynamic>?> fetchDashboardStats(
      {String timeRange = 'all'}) async {
    try {
      final response =
          await _apiService.get('/stats/dashboard?timeRange=$timeRange');
      return response;
    } catch (e) {
      debugPrint('Error fetching dashboard stats: $e');
      return null;
    }
  }

  /// Lấy thống kê doanh thu từ API /api/stats/revenue
  Future<Map<String, dynamic>?> fetchRevenueStats({
    String timeRange = 'all',
    String groupBy = 'month',
  }) async {
    try {
      final response = await _apiService
          .get('/stats/revenue?timeRange=$timeRange&groupBy=$groupBy');
      return response;
    } catch (e) {
      debugPrint('Error fetching revenue stats: $e');
      return null;
    }
  }

  // ==================== IMAGE UPLOAD ====================

  /// Upload ảnh từ file path (cho mobile)
  Future<String?> uploadImage(String filePath) async {
    try {
      final response = await _apiService.uploadFile('/upload', filePath);
      return response['url']?.toString() ?? response['imageUrl']?.toString();
    } catch (e) {
      debugPrint('Error uploading image: $e');
      return null;
    }
  }

  /// Upload ảnh từ bytes (cho web)
  Future<String?> uploadImageBytes(Uint8List bytes, String fileName) async {
    try {
      final response =
          await _apiService.uploadFileBytes('/upload', bytes, fileName);
      return response['url']?.toString() ?? response['imageUrl']?.toString();
    } catch (e) {
      debugPrint('Error uploading image bytes: $e');
      return null;
    }
  }

  // ==================== MODEL 3D UPLOAD ====================

  /// Upload model 3D từ file path (cho mobile)
  Future<String?> uploadModel3d(String filePath) async {
    try {
      // THAY ĐỔI: Đảm bảo fieldName là 'model3d'
      final response = await _apiService.uploadFile('/upload-3d', filePath,
          fieldName: 'model3d');
      return response['url']?.toString() ?? response['model3dUrl']?.toString();
    } catch (e) {
      debugPrint('Error uploading 3D model: $e');
      return null;
    }
  }

  /// Upload model 3D từ bytes (cho web)
  Future<String?> uploadModel3dBytes(Uint8List bytes, String fileName) async {
    try {
      // THAY ĐỔI: Đảm bảo fieldName là 'model3d'
      final response = await _apiService
          .uploadFileBytes('/upload-3d', bytes, fileName, fieldName: 'model3d');
      return response['url']?.toString() ?? response['model3dUrl']?.toString();
    } catch (e) {
      debugPrint('Error uploading 3D model bytes: $e');
      return null;
    }
  }

  // ==================== FILTER SETTERS ====================

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setFilterStatus(String status) {
    _filterStatus = status;
    notifyListeners();
  }

  void setSortBy(String sort) {
    _sortBy = sort;
    notifyListeners();
  }

  void setSelectedCategory(int? categoryId) {
    _selectedCategoryId = categoryId;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _filterStatus = 'all';
    _sortBy = 'name';
    _selectedCategoryId = null;
    notifyListeners();
  }

  void setOrderSearchQuery(String query) {
    _orderSearchQuery = query;
    notifyListeners();
  }

  void setOrderStatusFilter(String status) {
    _orderStatusFilter = status;
    notifyListeners();
  }

  void setUserSearchQuery(String query) {
    _userSearchQuery = query;
    notifyListeners();
  }

  void setUserRoleFilter(String role) {
    _userRoleFilter = role;
    notifyListeners();
  }

  void setUserStatusFilter(String status) {
    _userStatusFilter = status;
    notifyListeners();
  }

  void setCouponSearchQuery(String query) {
    _couponSearchQuery = query;
    notifyListeners();
  }

  void setCouponTypeFilter(String type) {
    _couponTypeFilter = type;
    notifyListeners();
  }

  void setCouponStatusFilter(String status) {
    _couponStatusFilter = status;
    notifyListeners();
  }

  void setPostSearchQuery(String query) {
    _postSearchQuery = query;
    notifyListeners();
  }

  // ==================== PRIVATE METHODS ====================

  void _calculateStats() {
    final all = allProducts;

    final totalProducts = all.length;
    final outOfStock = all.where((p) => p.stock <= 0).length;
    final lowStock = all.where((p) => p.stock > 0 && p.stock <= 10).length;
    final totalValue =
        all.fold<double>(0, (sum, p) => sum + (p.effectivePrice * p.stock));
    final avgRating = all.isEmpty
        ? 0.0
        : all.fold<double>(0, (sum, p) => sum + p.averageRating) / all.length;

    _stats = DashboardStats(
      totalProducts: totalProducts,
      outOfStock: outOfStock,
      lowStock: lowStock,
      totalValue: totalValue,
      avgRating: avgRating,
    );
  }
}

/// Dashboard Statistics
class DashboardStats {
  final int totalProducts;
  final int outOfStock;
  final int lowStock;
  final double totalValue;
  final double avgRating;

  DashboardStats({
    required this.totalProducts,
    required this.outOfStock,
    required this.lowStock,
    required this.totalValue,
    required this.avgRating,
  });

  factory DashboardStats.empty() {
    return DashboardStats(
      totalProducts: 0,
      outOfStock: 0,
      lowStock: 0,
      totalValue: 0,
      avgRating: 0,
    );
  }

  String get formattedTotalValue {
    if (totalValue >= 1e9) {
      return '${(totalValue / 1e9).toStringAsFixed(1)}B';
    } else if (totalValue >= 1e6) {
      return '${(totalValue / 1e6).toStringAsFixed(1)}M';
    } else if (totalValue >= 1e3) {
      return '${(totalValue / 1e3).toStringAsFixed(1)}K';
    }
    return totalValue.toStringAsFixed(0);
  }
}
