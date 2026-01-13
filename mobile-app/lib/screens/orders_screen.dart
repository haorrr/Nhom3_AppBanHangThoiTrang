import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/order_provider.dart';
import '../providers/auth_provider.dart';
import '../models/order.dart';
import '../utils/constants.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<OrderProvider>(context, listen: false).fetchOrders();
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
              title: const Text('Đơn hàng'),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            body: const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.shopping_bag_outlined,
                    size: 64,
                    color: Colors.grey,
                  ),
                  SizedBox(height: AppSpacing.md),
                  Text(
                    'Vui lòng đăng nhập để xem đơn hàng',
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
            title: const Text('Đơn hàng của tôi'),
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
                Tab(text: 'Chờ xử lý'),
                Tab(text: 'Đang chuẩn bị'),
                Tab(text: 'Đang giao'),
                Tab(text: 'Đã giao'),
                Tab(text: 'Đã hủy'),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.search),
                onPressed: () => _showSearchDialog(),
              ),
            ],
          ),
          body: Column(
            children: [
              if (_searchQuery.isNotEmpty) _buildSearchHeader(),
              _buildOrderStats(),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildOrderList('all'),
                    _buildOrderList('pending'),
                    _buildOrderList('processing'),
                    _buildOrderList('shipped'),
                    _buildOrderList('delivered'),
                    _buildOrderList('cancelled'),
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

  Widget _buildOrderStats() {
    return Consumer<OrderProvider>(
      builder: (context, orderProvider, child) {
        final stats = orderProvider.getOrderStatistics();

        return Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          color: Colors.white,
          child: Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Tổng đơn',
                  '${stats['totalOrders']}',
                  Icons.shopping_bag,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _buildStatCard(
                  'Chờ xử lý',
                  '${stats['statusCounts']['pending'] ?? 0}',
                  Icons.pending,
                  Colors.orange,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _buildStatCard(
                  'Đang giao',
                  '${stats['statusCounts']['shipped'] ?? 0}',
                  Icons.local_shipping,
                  Colors.purple,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _buildStatCard(
                  'Hoàn thành',
                  '${stats['statusCounts']['delivered'] ?? 0}',
                  Icons.check_circle,
                  Colors.green,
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

  Widget _buildOrderList(String status) {
    return Consumer<OrderProvider>(
      builder: (context, orderProvider, child) {
        if (orderProvider.isLoading && orderProvider.orders.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (orderProvider.errorMessage != null) {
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
                  orderProvider.errorMessage!,
                  style: TextStyle(
                    fontSize: AppFontSizes.md,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.md),
                ElevatedButton(
                  onPressed: () => orderProvider.fetchOrders(),
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          );
        }

        List<Order> filteredOrders = _getFilteredOrders(orderProvider, status);

        if (filteredOrders.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.shopping_bag_outlined,
                  size: 64,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  _getEmptyStateMessage(status),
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
          onRefresh: () => orderProvider.refreshOrders(),
          child: ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: filteredOrders.length,
            itemBuilder: (context, index) {
              final order = filteredOrders[index];
              return _buildOrderCard(order, orderProvider);
            },
          ),
        );
      },
    );
  }

  Widget _buildOrderCard(Order order, OrderProvider orderProvider) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () => _navigateToOrderDetail(order.id),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildOrderHeader(order),
              const SizedBox(height: AppSpacing.sm),
              _buildOrderItems(order),
              const SizedBox(height: AppSpacing.sm),
              _buildOrderFooter(order, orderProvider),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrderHeader(Order order) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Đơn hàng #${order.id}',
              style: const TextStyle(
                fontSize: AppFontSizes.md,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              order.formattedCreatedAt,
              style: TextStyle(
                fontSize: AppFontSizes.sm,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 4,
          ),
          decoration: BoxDecoration(
            color: _getStatusColor(order.status).withValues(alpha: 0.1),
            border: Border.all(color: _getStatusColor(order.status)),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _getStatusIcon(order.status),
                size: 14,
                color: _getStatusColor(order.status),
              ),
              const SizedBox(width: 4),
              Text(
                order.statusDisplay,
                style: TextStyle(
                  fontSize: AppFontSizes.xs,
                  fontWeight: FontWeight.w600,
                  color: _getStatusColor(order.status),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOrderItems(Order order) {
    final displayItems = order.items.take(2).toList();
    final remainingCount = order.items.length - displayItems.length;

    return Column(
      children: [
        ...displayItems
            .map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.network(
                          item.image ?? '',
                          width: 40,
                          height: 40,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              width: 40,
                              height: 40,
                              color: Colors.grey[200],
                              child: const Icon(
                                Icons.image,
                                color: Colors.grey,
                                size: 20,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: const TextStyle(
                                fontSize: AppFontSizes.sm,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (item.size != null || item.color != null)
                              Text(
                                '${item.size ?? ''} ${item.color ?? ''}'.trim(),
                                style: TextStyle(
                                  fontSize: AppFontSizes.xs,
                                  color: Colors.grey[600],
                                ),
                              ),
                          ],
                        ),
                      ),
                      Text(
                        'x${item.quantity}',
                        style: TextStyle(
                          fontSize: AppFontSizes.sm,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ))
            .toList(),
        if (remainingCount > 0)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              'Và $remainingCount sản phẩm khác',
              style: TextStyle(
                fontSize: AppFontSizes.xs,
                fontStyle: FontStyle.italic,
                color: Colors.grey[600],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildOrderFooter(Order order, OrderProvider orderProvider) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tổng cộng',
              style: TextStyle(
                fontSize: AppFontSizes.sm,
                color: Colors.grey[600],
              ),
            ),
            Text(
              order.formattedTotal,
              style: const TextStyle(
                fontSize: AppFontSizes.md,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        Row(
          children: [
            if (order.canBeCancelled) ...[
              OutlinedButton(
                onPressed: () => _cancelOrder(order, orderProvider),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                  minimumSize: const Size(60, 32),
                ),
                child: const Text(
                  'Hủy',
                  style: TextStyle(fontSize: AppFontSizes.sm),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
            ],
            ElevatedButton(
              onPressed: () => _navigateToOrderDetail(order.id),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(80, 32),
              ),
              child: const Text(
                'Xem chi tiết',
                style: TextStyle(fontSize: AppFontSizes.sm),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Helper methods
  List<Order> _getFilteredOrders(OrderProvider orderProvider, String status) {
    List<Order> orders;

    switch (status) {
      case 'pending':
        orders = orderProvider.pendingOrders;
        break;
      case 'processing':
        orders = orderProvider.processingOrders;
        break;
      case 'shipped':
        orders = orderProvider.shippedOrders;
        break;
      case 'delivered':
        orders = orderProvider.deliveredOrders;
        break;
      case 'cancelled':
        orders = orderProvider.cancelledOrders;
        break;
      default:
        orders = orderProvider.orders;
    }

    if (_searchQuery.isNotEmpty) {
      orders = orderProvider.searchOrders(_searchQuery);
    }

    return orders;
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'processing':
        return Colors.blue;
      case 'shipped':
        return Colors.purple;
      case 'delivered':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Icons.pending;
      case 'processing':
        return Icons.inventory;
      case 'shipped':
        return Icons.local_shipping;
      case 'delivered':
        return Icons.check_circle;
      case 'cancelled':
        return Icons.cancel;
      default:
        return Icons.info;
    }
  }

  String _getEmptyStateMessage(String status) {
    switch (status) {
      case 'pending':
        return 'Không có đơn hàng chờ xử lý nào';
      case 'processing':
        return 'Không có đơn hàng đang chuẩn bị nào';
      case 'shipped':
        return 'Không có đơn hàng đang giao nào';
      case 'delivered':
        return 'Không có đơn hàng đã giao nào';
      case 'cancelled':
        return 'Không có đơn hàng đã hủy nào';
      default:
        return 'Bạn chưa có đơn hàng nào';
    }
  }

  void _navigateToOrderDetail(int orderId) {
    Navigator.of(context).pushNamed('/order-detail', arguments: orderId);
  }

  void _showSearchDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Tìm kiếm đơn hàng'),
          content: TextField(
            controller: _searchController,
            decoration: const InputDecoration(
              hintText: 'Nhập mã đơn hàng hoặc tên sản phẩm...',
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

  Future<void> _cancelOrder(Order order, OrderProvider orderProvider) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Xác nhận hủy đơn hàng'),
          content: Text('Bạn có chắc chắn muốn hủy đơn hàng #${order.id}?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Không'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
              ),
              child: const Text('Hủy đơn hàng'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      final success = await orderProvider.cancelOrder(order.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(success
                ? 'Đã hủy đơn hàng thành công'
                : orderProvider.errorMessage ?? 'Không thể hủy đơn hàng'),
            backgroundColor: success ? Colors.green : AppColors.error,
          ),
        );
      }
    }
  }
}
