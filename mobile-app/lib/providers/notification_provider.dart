import 'package:flutter/foundation.dart';
import '../models/notification.dart';
import '../services/api_service.dart';

class NotificationProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();

  List<AppNotification> _notifications = [];
  bool _isLoading = false;
  String? _errorMessage;
  NotificationFilter? _currentFilter;

  // Getters
  List<AppNotification> get notifications => List.unmodifiable(_notifications);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  NotificationFilter? get currentFilter => _currentFilter;

  // Filtered notifications based on current filter
  List<AppNotification> get filteredNotifications {
    if (_currentFilter == null) return _notifications;
    return _notifications.applyFilter(_currentFilter!);
  }

  // Quick access to common filters
  List<AppNotification> get unreadNotifications =>
      _notifications.unreadNotifications;

  List<AppNotification> get todayNotifications =>
      _notifications.todayNotifications;

  List<AppNotification> get recentNotifications =>
      _notifications.recentNotifications;

  // Counts
  int get unreadCount => _notifications.unreadCount;
  int get todayCount => _notifications.todayCount;
  int get totalCount => _notifications.length;

  // Notification type counts
  Map<NotificationType, int> get typeCounts => _notifications.typeCounts;

  // Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  // ✅ FIXED: FETCH NOTIFICATIONS - Handle both List and Map responses
  Future<void> fetchNotifications() async {
    try {
      _setLoading(true);
      _errorMessage = null;

      debugPrint('[NotificationProvider] Fetching notifications');

      // ✅ FIXED: Use getRaw to get the raw response (can be List or Map)
      final response = await _apiService.getRaw('/notifications');

      // ✅ FIXED: Handle both List and Map responses properly
      List<dynamic> notificationsData;

      if (response is List) {
        // API returns: [notification1, notification2, ...]
        notificationsData = response;
        debugPrint(
            '[NotificationProvider] Response is List with ${notificationsData.length} items');
      } else if (response is Map<String, dynamic>) {
        // API returns: {'notifications': [...]} or {'data': [...]}
        notificationsData = response['notifications'] as List? ??
            response['data'] as List? ??
            [];
        debugPrint(
            '[NotificationProvider] Response is Map with notifications key');
      } else {
        notificationsData = [];
        debugPrint(
            '[NotificationProvider] Unknown response type: ${response.runtimeType}');
      }

      _notifications = notificationsData
          .map((notificationJson) => AppNotification.fromJson(
              notificationJson as Map<String, dynamic>))
          .toList();

      // Sort by creation date, newest first
      _notifications = _notifications.sortByDate();

      debugPrint(
          '[NotificationProvider] Fetched ${_notifications.length} notifications');
    } catch (e) {
      debugPrint('[NotificationProvider] Error fetching notifications: $e');
      _errorMessage = 'Lỗi tải thông báo: $e';
    } finally {
      _setLoading(false);
    }
  }

  // MARK NOTIFICATION AS READ
  Future<bool> markAsRead(int notificationId) async {
    try {
      debugPrint(
          '[NotificationProvider] Marking notification $notificationId as read');

      final response =
          await _apiService.put('/notifications/$notificationId/read', {});

      if (response['message'] != null) {
        // Update local notification
        final index = _notifications.indexWhere((n) => n.id == notificationId);
        if (index != -1) {
          _notifications[index] = _notifications[index].markAsRead();
          notifyListeners();
        }

        debugPrint(
            '[NotificationProvider] Marked notification $notificationId as read');
        return true;
      } else {
        throw Exception('Không thể đánh dấu đã đọc');
      }
    } catch (e) {
      debugPrint(
          '[NotificationProvider] Error marking notification as read: $e');
      _errorMessage = 'Lỗi đánh dấu đã đọc: $e';
      return false;
    }
  }

  // MARK ALL AS READ
  Future<bool> markAllAsRead() async {
    try {
      _setLoading(true);
      _errorMessage = null;

      debugPrint('[NotificationProvider] Marking all notifications as read');

      // Mark all unread notifications
      final unreadNotifications = _notifications.unreadNotifications;

      for (final notification in unreadNotifications) {
        await markAsRead(notification.id);
      }

      debugPrint(
          '[NotificationProvider] Marked all ${unreadNotifications.length} notifications as read');
      return true;
    } catch (e) {
      debugPrint('[NotificationProvider] Error marking all as read: $e');
      _errorMessage = 'Lỗi đánh dấu tất cả đã đọc: $e';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // DELETE NOTIFICATION
  Future<bool> deleteNotification(int notificationId) async {
    try {
      debugPrint(
          '[NotificationProvider] Deleting notification $notificationId');

      final response =
          await _apiService.delete('/notifications/$notificationId');

      if (response['message'] != null) {
        // Remove from local list
        _notifications.removeWhere((n) => n.id == notificationId);
        notifyListeners();

        debugPrint(
            '[NotificationProvider] Deleted notification $notificationId');
        return true;
      } else {
        throw Exception('Không thể xóa thông báo');
      }
    } catch (e) {
      debugPrint('[NotificationProvider] Error deleting notification: $e');
      _errorMessage = 'Lỗi xóa thông báo: $e';
      return false;
    }
  }

  // DELETE ALL NOTIFICATIONS
  Future<bool> deleteAllNotifications() async {
    try {
      _setLoading(true);
      _errorMessage = null;

      debugPrint('[NotificationProvider] Deleting all notifications');

      // Delete all notifications one by one (if no bulk delete API)
      final notificationIds = _notifications.map((n) => n.id).toList();

      for (final id in notificationIds) {
        await deleteNotification(id);
      }

      debugPrint(
          '[NotificationProvider] Deleted all ${notificationIds.length} notifications');
      return true;
    } catch (e) {
      debugPrint('[NotificationProvider] Error deleting all notifications: $e');
      _errorMessage = 'Lỗi xóa tất cả thông báo: $e';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // APPLY FILTER
  void applyFilter(NotificationFilter? filter) {
    _currentFilter = filter;
    debugPrint('[NotificationProvider] Applied filter: ${filter?.type}');
    notifyListeners();
  }

  // CLEAR FILTER
  void clearFilter() {
    _currentFilter = null;
    debugPrint('[NotificationProvider] Cleared filter');
    notifyListeners();
  }

  // FILTER BY TYPE
  void filterByType(NotificationType? type) {
    if (type == null) {
      clearFilter();
    } else {
      applyFilter(NotificationFilter(type: type));
    }
  }

  // FILTER BY READ STATUS
  void filterByReadStatus(bool? isRead) {
    if (isRead == null) {
      clearFilter();
    } else {
      applyFilter(NotificationFilter(isRead: isRead));
    }
  }

  // SEARCH NOTIFICATIONS
  List<AppNotification> searchNotifications(String query) {
    final results = filteredNotifications.search(query);
    debugPrint(
        '[NotificationProvider] Search "$query" returned ${results.length} results');
    return results;
  }

  // GET NOTIFICATIONS BY TYPE
  List<AppNotification> getNotificationsByType(NotificationType type) {
    return _notifications.filterByType(type);
  }

  // GET NOTIFICATIONS BY DATE RANGE
  List<AppNotification> getNotificationsByDateRange(
      DateTime startDate, DateTime endDate) {
    return _notifications
        .where((notification) =>
            notification.createdAt.isAfter(startDate) &&
            notification.createdAt
                .isBefore(endDate.add(const Duration(days: 1))))
        .toList();
  }

  // GET GROUPED NOTIFICATIONS
  Map<String, List<AppNotification>> getGroupedNotifications() {
    return filteredNotifications.groupByDate();
  }

  // GET NOTIFICATION STATISTICS
  Map<String, dynamic> getNotificationStatistics() {
    return {
      'total': totalCount,
      'unread': unreadCount,
      'today': todayCount,
      'recent': recentNotifications.length,
      'typeCounts': typeCounts,
      'hasUnread': unreadCount > 0,
      'oldestNotification':
          _notifications.isNotEmpty ? _notifications.last.createdAt : null,
      'newestNotification':
          _notifications.isNotEmpty ? _notifications.first.createdAt : null,
    };
  }

  // REFRESH NOTIFICATIONS
  Future<void> refreshNotifications() async {
    await fetchNotifications();
  }

  // ✅ FIXED: AUTO-REFRESH NOTIFICATIONS (for periodic updates)
  Future<void> autoRefreshNotifications() async {
    try {
      // Silent refresh without loading state
      final response = await _apiService.getRaw('/notifications');

      // ✅ FIXED: Handle both List and Map responses
      List<dynamic> notificationsData;

      if (response is List) {
        notificationsData = response;
      } else if (response is Map<String, dynamic>) {
        notificationsData = response['notifications'] as List? ??
            response['data'] as List? ??
            [];
      } else {
        notificationsData = [];
      }

      final newNotifications = notificationsData
          .map((notificationJson) => AppNotification.fromJson(
              notificationJson as Map<String, dynamic>))
          .toList()
          .sortByDate();

      // Check if there are new notifications
      final hasNewNotifications =
          newNotifications.length > _notifications.length ||
              (newNotifications.isNotEmpty &&
                  _notifications.isNotEmpty &&
                  newNotifications.first.id != _notifications.first.id);

      _notifications = newNotifications;

      if (hasNewNotifications) {
        debugPrint(
            '[NotificationProvider] Found new notifications during auto-refresh');
        notifyListeners();
      }
    } catch (e) {
      debugPrint('[NotificationProvider] Error during auto-refresh: $e');
      // Don't set error message for background refresh
    }
  }

  // CLEAR ALL DATA
  void clearAllData() {
    _notifications.clear();
    _currentFilter = null;
    _errorMessage = null;
    notifyListeners();
  }

  // GET UNREAD NOTIFICATIONS COUNT BY TYPE
  Map<NotificationType, int> getUnreadCountsByType() {
    final unreadNotifications = _notifications.unreadNotifications;
    return unreadNotifications.typeCounts;
  }

  // CHECK IF HAS NOTIFICATIONS OF TYPE
  bool hasNotificationsOfType(NotificationType type) {
    return _notifications.any((n) => n.type == type);
  }

  // GET LATEST NOTIFICATION OF TYPE
  AppNotification? getLatestNotificationOfType(NotificationType type) {
    final typeNotifications = _notifications.filterByType(type);
    return typeNotifications.isNotEmpty ? typeNotifications.first : null;
  }

  // SIMULATE RECEIVING NEW NOTIFICATION (for testing)
  void addNotification(AppNotification notification) {
    _notifications.insert(0, notification);
    debugPrint(
        '[NotificationProvider] Added new notification: ${notification.title}');
    notifyListeners();
  }

  // GET BADGE COUNT (for app icon)
  int get badgeCount => unreadCount > 99 ? 99 : unreadCount;

  // CHECK IF SHOULD SHOW BADGE
  bool get shouldShowBadge => unreadCount > 0;

  // FORMAT BADGE COUNT
  String get formattedBadgeCount {
    if (unreadCount == 0) return '';
    if (unreadCount > 99) return '99+';
    return unreadCount.toString();
  }

  // GET NOTIFICATION SUMMARY FOR UI
  Map<String, dynamic> getNotificationSummary() {
    final summary = getNotificationStatistics();

    return {
      ...summary,
      'badgeCount': badgeCount,
      'shouldShowBadge': shouldShowBadge,
      'formattedBadgeCount': formattedBadgeCount,
      'hasRecentActivity': recentNotifications.isNotEmpty,
      'mostRecentType':
          _notifications.isNotEmpty ? _notifications.first.typeDisplay : null,
    };
  }
}
