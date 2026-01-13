class AppNotification {
  final int id;
  final String title;
  final String message;
  final String? link;
  final int? userId; // null for global notifications
  final bool isRead;
  final DateTime createdAt;
  final DateTime? updatedAt;

  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    this.link,
    this.userId,
    required this.isRead,
    required this.createdAt,
    this.updatedAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] ?? 0,
      title: json['title'] ?? '',
      message: json['message'] ?? '',
      link: json['link'],
      userId: json['userId'],
      isRead: _parseBool(json['isRead']),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt']) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'message': message,
      'link': link,
      'userId': userId,
      'isRead': isRead,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  // Computed properties
  bool get isGlobal => userId == null;

  bool get isPersonal => userId != null;

  bool get isUnread => !isRead;

  NotificationType get type {
    final titleLower = title.toLowerCase();
    final messageLower = message.toLowerCase();

    if (titleLower.contains('đơn hàng') || messageLower.contains('đơn hàng')) {
      return NotificationType.order;
    }

    if (titleLower.contains('mã giảm giá') ||
        messageLower.contains('mã giảm giá') ||
        titleLower.contains('giảm giá') ||
        messageLower.contains('giảm giá')) {
      return NotificationType.coupon;
    }

    if (titleLower.contains('sản phẩm') || messageLower.contains('sản phẩm')) {
      return NotificationType.product;
    }

    if (titleLower.contains('bài viết') || messageLower.contains('bài viết')) {
      return NotificationType.post;
    }

    if (titleLower.contains('bình luận') ||
        messageLower.contains('bình luận') ||
        titleLower.contains('phản hồi') ||
        messageLower.contains('phản hồi')) {
      return NotificationType.comment;
    }

    if (titleLower.contains('thanh toán') ||
        messageLower.contains('thanh toán')) {
      return NotificationType.payment;
    }

    if (titleLower.contains('vận chuyển') ||
        messageLower.contains('vận chuyển') ||
        titleLower.contains('giao hàng') ||
        messageLower.contains('giao hàng')) {
      return NotificationType.shipping;
    }

    return NotificationType.general;
  }

  String get typeDisplay {
    switch (type) {
      case NotificationType.order:
        return 'Đơn hàng';
      case NotificationType.coupon:
        return 'Mã giảm giá';
      case NotificationType.product:
        return 'Sản phẩm';
      case NotificationType.post:
        return 'Bài viết';
      case NotificationType.comment:
        return 'Bình luận';
      case NotificationType.payment:
        return 'Thanh toán';
      case NotificationType.shipping:
        return 'Vận chuyển';
      case NotificationType.general:
        return 'Thông báo';
    }
  }

  // Time formatting
  String get formattedCreatedAt {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inMinutes < 1) {
      return 'Vừa xong';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} phút trước';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} giờ trước';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} ngày trước';
    } else {
      return '${createdAt.day.toString().padLeft(2, '0')}/'
          '${createdAt.month.toString().padLeft(2, '0')}/'
          '${createdAt.year}';
    }
  }

  String get formattedDate {
    return '${createdAt.day.toString().padLeft(2, '0')}/'
        '${createdAt.month.toString().padLeft(2, '0')}/'
        '${createdAt.year} '
        '${createdAt.hour.toString().padLeft(2, '0')}:'
        '${createdAt.minute.toString().padLeft(2, '0')}';
  }

  // Age in different units
  bool get isToday {
    final now = DateTime.now();
    return createdAt.year == now.year &&
        createdAt.month == now.month &&
        createdAt.day == now.day;
  }

  bool get isYesterday {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    return createdAt.year == yesterday.year &&
        createdAt.month == yesterday.month &&
        createdAt.day == yesterday.day;
  }

  bool get isThisWeek {
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    return createdAt.isAfter(weekStart);
  }

  bool get isRecent => DateTime.now().difference(createdAt).inHours < 24;

  int get ageInHours => DateTime.now().difference(createdAt).inHours;
  int get ageInDays => DateTime.now().difference(createdAt).inDays;

  // Priority level (for sorting and display)
  NotificationPriority get priority {
    if (type == NotificationType.order || type == NotificationType.payment) {
      return NotificationPriority.high;
    }

    if (type == NotificationType.coupon || type == NotificationType.shipping) {
      return NotificationPriority.medium;
    }

    return NotificationPriority.low;
  }

  // Check if notification has actionable link
  bool get hasAction => link != null && link!.isNotEmpty;

  // Get notification icon based on type
  String get iconPath {
    switch (type) {
      case NotificationType.order:
        return 'assets/icons/order.png';
      case NotificationType.coupon:
        return 'assets/icons/discount.png';
      case NotificationType.product:
        return 'assets/icons/product.png';
      case NotificationType.post:
        return 'assets/icons/blog.png';
      case NotificationType.comment:
        return 'assets/icons/comment.png';
      case NotificationType.payment:
        return 'assets/icons/payment.png';
      case NotificationType.shipping:
        return 'assets/icons/shipping.png';
      case NotificationType.general:
        return 'assets/icons/bell.png';
    }
  }

  // Create a copy with updated fields
  AppNotification copyWith({
    int? id,
    String? title,
    String? message,
    String? link,
    int? userId,
    bool? isRead,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AppNotification(
      id: id ?? this.id,
      title: title ?? this.title,
      message: message ?? this.message,
      link: link ?? this.link,
      userId: userId ?? this.userId,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Mark as read
  AppNotification markAsRead() {
    return copyWith(isRead: true, updatedAt: DateTime.now());
  }

  // Helper method to parse boolean
  static bool _parseBool(dynamic value) {
    if (value == null) return false;
    if (value is bool) return value;
    if (value is int) return value != 0;
    if (value is String) {
      return value.toLowerCase() == 'true' ||
          value == '1' ||
          value.toLowerCase() == 'yes';
    }
    return false;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppNotification &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'AppNotification{id: $id, title: $title, isRead: $isRead}';
  }
}

// Notification types enum
enum NotificationType {
  general,
  order,
  coupon,
  product,
  post,
  comment,
  payment,
  shipping,
}

// Notification priority enum
enum NotificationPriority {
  low,
  medium,
  high,
}

// Notification filter class
class NotificationFilter {
  final NotificationType? type;
  final bool? isRead;
  final bool? isToday;
  final NotificationPriority? priority;

  NotificationFilter({
    this.type,
    this.isRead,
    this.isToday,
    this.priority,
  });

  bool matches(AppNotification notification) {
    if (type != null && notification.type != type) return false;
    if (isRead != null && notification.isRead != isRead) return false;
    if (isToday != null && notification.isToday != isToday) return false;
    if (priority != null && notification.priority != priority) return false;

    return true;
  }
}

// Extension for notification list operations
extension NotificationListExtensions on List<AppNotification> {
  List<AppNotification> get unreadNotifications =>
      where((notification) => notification.isUnread).toList();

  List<AppNotification> get readNotifications =>
      where((notification) => notification.isRead).toList();

  List<AppNotification> get todayNotifications =>
      where((notification) => notification.isToday).toList();

  List<AppNotification> get recentNotifications =>
      where((notification) => notification.isRecent).toList();

  List<AppNotification> filterByType(NotificationType type) =>
      where((notification) => notification.type == type).toList();

  List<AppNotification> filterByPriority(NotificationPriority priority) =>
      where((notification) => notification.priority == priority).toList();

  List<AppNotification> applyFilter(NotificationFilter filter) =>
      where((notification) => filter.matches(notification)).toList();

  // Sort by different criteria
  List<AppNotification> sortByDate({bool ascending = false}) {
    final sorted = [...this];
    sorted.sort((a, b) => ascending
        ? a.createdAt.compareTo(b.createdAt)
        : b.createdAt.compareTo(a.createdAt));
    return sorted;
  }

  List<AppNotification> sortByPriority({bool ascending = false}) {
    final sorted = [...this];
    sorted.sort((a, b) {
      final priorityA = a.priority.index;
      final priorityB = b.priority.index;
      return ascending
          ? priorityA.compareTo(priorityB)
          : priorityB.compareTo(priorityA);
    });
    return sorted;
  }

  // Group notifications
  Map<String, List<AppNotification>> groupByDate() {
    final Map<String, List<AppNotification>> groups = {};

    for (final notification in this) {
      String dateKey;
      if (notification.isToday) {
        dateKey = 'Hôm nay';
      } else if (notification.isYesterday) {
        dateKey = 'Hôm qua';
      } else if (notification.isThisWeek) {
        dateKey = 'Tuần này';
      } else {
        dateKey = 'Cũ hơn';
      }

      groups[dateKey] ??= [];
      groups[dateKey]!.add(notification);
    }

    return groups;
  }

  Map<NotificationType, List<AppNotification>> groupByType() {
    final Map<NotificationType, List<AppNotification>> groups = {};

    for (final notification in this) {
      groups[notification.type] ??= [];
      groups[notification.type]!.add(notification);
    }

    return groups;
  }

  // Statistics
  int get unreadCount => unreadNotifications.length;
  int get todayCount => todayNotifications.length;

  Map<NotificationType, int> get typeCounts {
    final Map<NotificationType, int> counts = {};
    for (final notification in this) {
      counts[notification.type] = (counts[notification.type] ?? 0) + 1;
    }
    return counts;
  }

  // Search notifications
  List<AppNotification> search(String query) {
    if (query.isEmpty) return this;

    final lowerQuery = query.toLowerCase();
    return where((notification) =>
        notification.title.toLowerCase().contains(lowerQuery) ||
        notification.message.toLowerCase().contains(lowerQuery)).toList();
  }
}
