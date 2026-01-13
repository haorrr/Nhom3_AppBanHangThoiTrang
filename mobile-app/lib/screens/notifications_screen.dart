import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/notification_provider.dart';
import '../providers/auth_provider.dart';
import '../models/notification.dart';
import '../utils/constants.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 8, vsync: this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<NotificationProvider>(context, listen: false)
          .fetchNotifications();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        if (authProvider.user == null) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Thông báo'),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            body: const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.notifications_off,
                    size: 64,
                    color: Colors.grey,
                  ),
                  SizedBox(height: AppSpacing.md),
                  Text(
                    'Vui lòng đăng nhập để xem thông báo',
                    style: TextStyle(
                      fontSize: AppFontSizes.md,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.backgroundGray,
          appBar: AppBar(
            title: const Text('Thông báo'),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            bottom: TabBar(
              controller: _tabController,
              isScrollable: true,
              indicatorColor: Colors.white,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              tabs: const [
                Tab(text: 'Tất cả'),
                Tab(text: 'Chưa đọc'),
                Tab(text: 'Đơn hàng'),
                Tab(text: 'Giảm giá'),
                Tab(text: 'Sản phẩm'),
                Tab(text: 'Thanh toán'),
                Tab(text: 'Vận chuyển'),
                Tab(text: 'Khác'),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.search),
                onPressed: () => _showSearchDialog(),
              ),
              PopupMenuButton<String>(
                onSelected: _handleMenuAction,
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'mark_all_read',
                    child: ListTile(
                      leading: Icon(Icons.done_all),
                      title: Text('Đánh dấu tất cả đã đọc'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete_all',
                    child: ListTile(
                      leading: Icon(Icons.delete_sweep),
                      title: Text('Xóa tất cả'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: Column(
            children: [
              if (_searchQuery.isNotEmpty) _buildSearchHeader(),
              _buildNotificationStats(),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildNotificationList(null),
                    _buildNotificationList(NotificationFilter(isRead: false)),
                    _buildNotificationList(
                        NotificationFilter(type: NotificationType.order)),
                    _buildNotificationList(
                        NotificationFilter(type: NotificationType.coupon)),
                    _buildNotificationList(
                        NotificationFilter(type: NotificationType.product)),
                    _buildNotificationList(
                        NotificationFilter(type: NotificationType.payment)),
                    _buildNotificationList(
                        NotificationFilter(type: NotificationType.shipping)),
                    _buildNotificationList(
                        NotificationFilter(type: NotificationType.general)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSearchHeader() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      color: Colors.white,
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Kết quả tìm kiếm cho: "$_searchQuery"',
              style: const TextStyle(
                fontSize: AppFontSizes.sm,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () {
              setState(() {
                _searchQuery = '';
                _searchController.clear();
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationStats() {
    return Consumer<NotificationProvider>(
      builder: (context, notificationProvider, child) {
        final summary = notificationProvider.getNotificationSummary();

        return Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          color: Colors.white,
          child: Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Tổng cộng',
                  '${summary['total']}',
                  Icons.notifications,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _buildStatCard(
                  'Chưa đọc',
                  '${summary['unread']}',
                  Icons.notifications_active,
                  Colors.red,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _buildStatCard(
                  'Hôm nay',
                  '${summary['today']}',
                  Icons.today,
                  Colors.green,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _buildStatCard(
                  'Gần đây',
                  '${summary['recent']}',
                  Icons.schedule,
                  Colors.orange,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: AppFontSizes.sm,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              fontSize: AppFontSizes.xs,
              color: color,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationList(NotificationFilter? filter) {
    return Consumer<NotificationProvider>(
      builder: (context, notificationProvider, child) {
        if (notificationProvider.isLoading &&
            notificationProvider.notifications.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (notificationProvider.errorMessage != null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 64,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  notificationProvider.errorMessage!,
                  style: TextStyle(
                    fontSize: AppFontSizes.md,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.md),
                ElevatedButton(
                  onPressed: () => notificationProvider.fetchNotifications(),
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          );
        }

        // Apply filter
        if (filter != null) {
          notificationProvider.applyFilter(filter);
        } else {
          notificationProvider.clearFilter();
        }

        List<AppNotification> notifications = _searchQuery.isNotEmpty
            ? notificationProvider.searchNotifications(_searchQuery)
            : notificationProvider.filteredNotifications;

        if (notifications.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.notifications_none,
                  size: 64,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  _getEmptyStateMessage(filter),
                  style: TextStyle(
                    fontSize: AppFontSizes.md,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () => notificationProvider.refreshNotifications(),
          child: ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.sm),
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final notification = notifications[index];
              return _buildNotificationCard(notification);
            },
          ),
        );
      },
    );
  }

  Widget _buildNotificationCard(AppNotification notification) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      elevation: notification.isUnread ? 2 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: notification.isUnread
            ? const BorderSide(color: AppColors.primary, width: 1)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: () => _handleNotificationTap(notification),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: notification.isUnread
                ? AppColors.primary.withValues(alpha: 0.05)
                : Colors.white,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildNotificationIcon(notification),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: TextStyle(
                              fontSize: AppFontSizes.md,
                              fontWeight: notification.isUnread
                                  ? FontWeight.bold
                                  : FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (notification.isUnread)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      notification.message,
                      style: TextStyle(
                        fontSize: AppFontSizes.sm,
                        color: Colors.grey[600],
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        _buildNotificationTypeBadge(notification.type),
                        const Spacer(),
                        Text(
                          notification.formattedCreatedAt,
                          style: TextStyle(
                            fontSize: AppFontSizes.xs,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (action) =>
                    _handleNotificationAction(action, notification),
                itemBuilder: (context) => [
                  if (notification.isUnread)
                    const PopupMenuItem(
                      value: 'mark_read',
                      child: ListTile(
                        leading: Icon(Icons.done),
                        title: Text('Đánh dấu đã đọc'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      leading: Icon(Icons.delete),
                      title: Text('Xóa'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
                child: Icon(
                  Icons.more_vert,
                  color: Colors.grey[400],
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationIcon(AppNotification notification) {
    IconData icon;
    Color color;

    switch (notification.type) {
      case NotificationType.order:
        icon = Icons.shopping_bag;
        color = Colors.blue;
        break;
      case NotificationType.coupon:
        icon = Icons.local_offer;
        color = Colors.green;
        break;
      case NotificationType.product:
        icon = Icons.inventory;
        color = Colors.purple;
        break;
      case NotificationType.payment:
        icon = Icons.payment;
        color = Colors.orange;
        break;
      case NotificationType.shipping:
        icon = Icons.local_shipping;
        color = Colors.teal;
        break;
      case NotificationType.comment:
        icon = Icons.comment;
        color = Colors.cyan;
        break;
      case NotificationType.post:
        icon = Icons.article;
        color = Colors.indigo;
        break;
      default:
        icon = Icons.notifications;
        color = Colors.grey;
    }

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        icon,
        color: color,
        size: 20,
      ),
    );
  }

  Widget _buildNotificationTypeBadge(NotificationType type) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: _getTypeColor(type).withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        _getTypeDisplayName(type),
        style: TextStyle(
          fontSize: AppFontSizes.xs,
          color: _getTypeColor(type),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // Helper methods
  String _getEmptyStateMessage(NotificationFilter? filter) {
    if (filter?.type != null) {
      switch (filter!.type!) {
        case NotificationType.order:
          return 'Không có thông báo đơn hàng nào';
        case NotificationType.coupon:
          return 'Không có thông báo giảm giá nào';
        case NotificationType.product:
          return 'Không có thông báo sản phẩm nào';
        case NotificationType.payment:
          return 'Không có thông báo thanh toán nào';
        case NotificationType.shipping:
          return 'Không có thông báo vận chuyển nào';
        default:
          return 'Không có thông báo nào';
      }
    }

    if (filter?.isRead == false) {
      return 'Không có thông báo chưa đọc nào';
    }

    return 'Bạn chưa có thông báo nào';
  }

  Color _getTypeColor(NotificationType type) {
    switch (type) {
      case NotificationType.order:
        return Colors.blue;
      case NotificationType.coupon:
        return Colors.green;
      case NotificationType.product:
        return Colors.purple;
      case NotificationType.payment:
        return Colors.orange;
      case NotificationType.shipping:
        return Colors.teal;
      case NotificationType.comment:
        return Colors.cyan;
      case NotificationType.post:
        return Colors.indigo;
      default:
        return Colors.grey;
    }
  }

  String _getTypeDisplayName(NotificationType type) {
    switch (type) {
      case NotificationType.order:
        return 'Đơn hàng';
      case NotificationType.coupon:
        return 'Giảm giá';
      case NotificationType.product:
        return 'Sản phẩm';
      case NotificationType.payment:
        return 'Thanh toán';
      case NotificationType.shipping:
        return 'Vận chuyển';
      case NotificationType.comment:
        return 'Bình luận';
      case NotificationType.post:
        return 'Bài viết';
      default:
        return 'Khác';
    }
  }

  void _showSearchDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Tìm kiếm thông báo'),
          content: TextField(
            controller: _searchController,
            decoration: const InputDecoration(
              hintText: 'Nhập từ khóa...',
              border: OutlineInputBorder(),
            ),
            autofocus: true,
            onSubmitted: (value) {
              Navigator.of(context).pop();
              setState(() {
                _searchQuery = value.trim();
              });
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                setState(() {
                  _searchQuery = _searchController.text.trim();
                });
              },
              child: const Text('Tìm kiếm'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleMenuAction(String action) async {
    final notificationProvider =
        Provider.of<NotificationProvider>(context, listen: false);

    switch (action) {
      case 'mark_all_read':
        final confirmed = await _showConfirmDialog(
          'Đánh dấu tất cả đã đọc',
          'Bạn có chắc chắn muốn đánh dấu tất cả thông báo là đã đọc?',
        );

        if (confirmed) {
          final success = await notificationProvider.markAllAsRead();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(success
                    ? 'Đã đánh dấu tất cả thông báo là đã đọc'
                    : 'Không thể đánh dấu tất cả đã đọc'),
                backgroundColor: success ? Colors.green : AppColors.error,
              ),
            );
          }
        }
        break;

      case 'delete_all':
        final confirmed = await _showConfirmDialog(
          'Xóa tất cả thông báo',
          'Bạn có chắc chắn muốn xóa tất cả thông báo?\n\nHành động này không thể hoàn tác.',
        );

        if (confirmed) {
          final success = await notificationProvider.deleteAllNotifications();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(success
                    ? 'Đã xóa tất cả thông báo'
                    : 'Không thể xóa tất cả thông báo'),
                backgroundColor: success ? Colors.green : AppColors.error,
              ),
            );
          }
        }
        break;
    }
  }

  Future<void> _handleNotificationAction(
      String action, AppNotification notification) async {
    final notificationProvider =
        Provider.of<NotificationProvider>(context, listen: false);

    switch (action) {
      case 'mark_read':
        final success = await notificationProvider.markAsRead(notification.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  success ? 'Đã đánh dấu đã đọc' : 'Không thể đánh dấu đã đọc'),
              backgroundColor: success ? Colors.green : AppColors.error,
            ),
          );
        }
        break;

      case 'delete':
        final confirmed = await _showConfirmDialog(
          'Xóa thông báo',
          'Bạn có chắc chắn muốn xóa thông báo này?',
        );

        if (confirmed) {
          final success =
              await notificationProvider.deleteNotification(notification.id);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                    success ? 'Đã xóa thông báo' : 'Không thể xóa thông báo'),
                backgroundColor: success ? Colors.green : AppColors.error,
              ),
            );
          }
        }
        break;
    }
  }

  Future<void> _handleNotificationTap(AppNotification notification) async {
    final notificationProvider =
        Provider.of<NotificationProvider>(context, listen: false);

    // Mark as read if unread
    if (notification.isUnread) {
      await notificationProvider.markAsRead(notification.id);
    }

    // Navigate to the link if available
    if (notification.hasAction) {
      _navigateToNotificationLink(notification.link!);
    } else {
      // Show detailed notification dialog
      _showNotificationDetailDialog(notification);
    }
  }

  void _navigateToNotificationLink(String link) {
    if (link.contains('/orders') || link.contains('/don-hang')) {
      Navigator.of(context).pushNamed('/orders');
    } else if (link.contains('/coupons') || link.contains('/ma-giam-gia')) {
      Navigator.of(context).pushNamed('/coupons');
    } else if (link.contains('/products') || link.contains('/san-pham')) {
      Navigator.of(context).pushNamed('/products');
    } else if (link.contains('/profile') || link.contains('/ho-so')) {
      Navigator.of(context).pushNamed('/profile');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Liên kết không được hỗ trợ'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _showNotificationDetailDialog(AppNotification notification) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Row(
            children: [
              _buildNotificationIcon(notification),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  notification.title,
                  style: const TextStyle(fontSize: AppFontSizes.md),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                notification.message,
                style: const TextStyle(
                  fontSize: AppFontSizes.sm,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  _buildNotificationTypeBadge(notification.type),
                  const Spacer(),
                  Text(
                    notification.formattedDate,
                    style: TextStyle(
                      fontSize: AppFontSizes.xs,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Đóng'),
            ),
            if (notification.hasAction)
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  _navigateToNotificationLink(notification.link!);
                },
                child: const Text('Xem chi tiết'),
              ),
          ],
        );
      },
    );
  }

  Future<bool> _showConfirmDialog(String title, String content) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(title),
          content: Text(content),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
              ),
              child: const Text('Xác nhận'),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }
}
