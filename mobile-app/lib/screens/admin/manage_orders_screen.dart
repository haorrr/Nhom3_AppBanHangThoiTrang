import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/admin_provider.dart';
import '../../models/admin_models.dart';
import '../../widgets/admin_layout.dart';
import '../../utils/constants.dart';

/// ManageOrdersScreen - Quản lý đơn hàng
class ManageOrdersScreen extends StatefulWidget {
  const ManageOrdersScreen({super.key});

  @override
  State<ManageOrdersScreen> createState() => _ManageOrdersScreenState();
}

class _ManageOrdersScreenState extends State<ManageOrdersScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadOrders();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadOrders() async {
    final adminProvider = Provider.of<AdminProvider>(context, listen: false);
    await adminProvider.fetchOrders();
  }

  Future<void> _refreshOrders() async {
    setState(() => _isRefreshing = true);
    await _loadOrders();
    if (mounted) {
      setState(() => _isRefreshing = false);
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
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
    switch (status) {
      case 'pending':
        return Icons.access_time;
      case 'processing':
        return Icons.sync;
      case 'shipped':
        return Icons.local_shipping;
      case 'delivered':
        return Icons.check_circle;
      case 'cancelled':
        return Icons.cancel;
      default:
        return Icons.help;
    }
  }

  void _showOrderDetailModal(AdminOrder order) async {
    final adminProvider = Provider.of<AdminProvider>(context, listen: false);
    final detailedOrder = await adminProvider.fetchOrderDetail(order.id);

    if (detailedOrder != null && mounted) {
      showDialog(
        context: context,
        builder: (context) => _OrderDetailModal(
          order: detailedOrder,
          onClose: () => Navigator.pop(context),
          onUpdateStatus: (status) async {
            Navigator.pop(context);
            final success =
                await adminProvider.updateOrderStatus(order.id, status);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(success
                      ? 'Cập nhật trạng thái thành công'
                      : 'Có lỗi xảy ra'),
                  backgroundColor: success ? Colors.green : Colors.red,
                ),
              );
            }
          },
        ),
      );
    }
  }

  void _showUpdateTrackingDialog(AdminOrder order) {
    final controller = TextEditingController(text: order.trackingOrder ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Cập Nhật Mã Vận Đơn'),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: 'Mã vận đơn',
            hintText: 'Nhập mã vận đơn...',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final adminProvider =
                  Provider.of<AdminProvider>(context, listen: false);
              final success = await adminProvider.updateTrackingOrder(
                  order.id, controller.text);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success
                        ? 'Cập nhật mã vận đơn thành công'
                        : 'Có lỗi xảy ra'),
                    backgroundColor: success ? Colors.green : Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF3B82F6),
              foregroundColor: Colors.white,
            ),
            child: const Text('Cập nhật'),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(AdminOrder order) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red, size: 28),
            SizedBox(width: 12),
            Text('Xác nhận xóa'),
          ],
        ),
        content: Text('Bạn có chắc muốn xóa đơn hàng #${order.id}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final adminProvider =
                  Provider.of<AdminProvider>(context, listen: false);
              final success = await adminProvider.deleteOrder(order.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content:
                        Text(success ? 'Đã xóa đơn hàng' : 'Không thể xóa'),
                    backgroundColor: success ? Colors.green : Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AdminLayout(
      title: 'Quản Lý Đơn Hàng',
      child: Consumer<AdminProvider>(
        builder: (context, adminProvider, child) {
          return RefreshIndicator(
            onRefresh: _refreshOrders,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildStatsCards(adminProvider),
                  const SizedBox(height: 24),
                  _buildFilters(adminProvider),
                  const SizedBox(height: 24),
                  _buildOrdersList(adminProvider),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatsCards(AdminProvider adminProvider) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 1000
            ? 5
            : constraints.maxWidth > 600
                ? 3
                : 2;

        return GridView.count(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: constraints.maxWidth < 600 ? 1.3 : 1.5,
          children: [
            _StatCard(
              icon: Icons.shopping_bag,
              title: 'Tổng đơn',
              value: adminProvider.totalOrders.toString(),
              color: const Color(0xFF3B82F6),
            ),
            _StatCard(
              icon: Icons.access_time,
              title: 'Chờ xử lý',
              value: adminProvider.pendingOrders.toString(),
              color: Colors.orange,
            ),
            _StatCard(
              icon: Icons.local_shipping,
              title: 'Đang giao',
              value: adminProvider.shippedOrders.toString(),
              color: Colors.purple,
            ),
            _StatCard(
              icon: Icons.check_circle,
              title: 'Hoàn thành',
              value: adminProvider.deliveredOrders.toString(),
              color: Colors.green,
            ),
            _StatCard(
              icon: Icons.cancel,
              title: 'Đã hủy',
              value: adminProvider.cancelledOrders.toString(),
              color: Colors.red,
            ),
          ],
        );
      },
    );
  }

  Widget _buildFilters(AdminProvider adminProvider) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 16,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 280,
            child: TextField(
              controller: _searchController,
              onChanged: (value) => adminProvider.setOrderSearchQuery(value),
              decoration: InputDecoration(
                hintText: 'Tìm theo ID, email, phone...',
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
          ),
          SizedBox(
            width: 180,
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: 'Trạng thái',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: adminProvider.orderStatusFilter,
                  isExpanded: true,
                  isDense: true,
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('Tất cả')),
                    DropdownMenuItem(
                        value: 'pending', child: Text('Chờ xử lý')),
                    DropdownMenuItem(
                        value: 'processing', child: Text('Đang xử lý')),
                    DropdownMenuItem(
                        value: 'shipped', child: Text('Đang giao')),
                    DropdownMenuItem(
                        value: 'delivered', child: Text('Đã giao')),
                    DropdownMenuItem(value: 'cancelled', child: Text('Đã hủy')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      adminProvider.setOrderStatusFilter(value);
                    }
                  },
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: _isRefreshing ? null : _refreshOrders,
            icon: _isRefreshing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.refresh, color: Color(0xFF3B82F6)),
            tooltip: 'Làm mới',
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersList(AdminProvider adminProvider) {
    if (adminProvider.isLoadingOrders) {
      return _buildLoadingState();
    }

    final orders = adminProvider.filteredOrders;

    if (orders.isEmpty) {
      return _buildEmptyState();
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Text(
                  '${orders.length} đơn hàng',
                  style: TextStyle(
                      fontWeight: FontWeight.w600, color: Colors.grey[700]),
                ),
              ],
            ),
          ),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: orders.length,
            separatorBuilder: (_, __) =>
                Divider(height: 1, color: Colors.grey[200]),
            itemBuilder: (context, index) {
              final order = orders[index];
              return _OrderListTile(
                order: order,
                statusColor: _getStatusColor(order.status),
                statusIcon: _getStatusIcon(order.status),
                onView: () => _showOrderDetailModal(order),
                onUpdateTracking: () => _showUpdateTrackingDialog(order),
                onDelete: () => _showDeleteConfirmation(order),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return Container(
      padding: const EdgeInsets.all(60),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Center(child: CircularProgressIndicator()),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(60),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shopping_bag_outlined,
                size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Không có đơn hàng nào',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== WIDGETS ====================

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
                fontSize: 20, fontWeight: FontWeight.bold, color: color),
          ),
          Text(title, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
        ],
      ),
    );
  }
}

class _OrderListTile extends StatelessWidget {
  final AdminOrder order;
  final Color statusColor;
  final IconData statusIcon;
  final VoidCallback onView;
  final VoidCallback onUpdateTracking;
  final VoidCallback onDelete;

  const _OrderListTile({
    required this.order,
    required this.statusColor,
    required this.statusIcon,
    required this.onView,
    required this.onUpdateTracking,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      leading: CircleAvatar(
        backgroundColor: statusColor.withValues(alpha: 0.1),
        child: Icon(statusIcon, color: statusColor, size: 20),
      ),
      title: Row(
        children: [
          Text('#${order.id}',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              order.statusLabel,
              style: TextStyle(
                  fontSize: 11,
                  color: statusColor,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(order.email, style: TextStyle(color: Colors.grey[600])),
          Row(
            children: [
              Text(order.formattedTotal,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, color: Color(0xFF3B82F6))),
              const SizedBox(width: 12),
              Text(formatDate(order.createdAt),
                  style: TextStyle(fontSize: 12, color: Colors.grey[500])),
            ],
          ),
          if (order.trackingOrder != null && order.trackingOrder!.isNotEmpty)
            Text(
              'Mã vận đơn: ${order.trackingOrder}',
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
        ],
      ),
      trailing: PopupMenuButton<String>(
        onSelected: (value) {
          switch (value) {
            case 'view':
              onView();
              break;
            case 'tracking':
              onUpdateTracking();
              break;
            case 'delete':
              onDelete();
              break;
          }
        },
        itemBuilder: (context) => [
          const PopupMenuItem(
              value: 'view',
              child: Row(children: [
                Icon(Icons.visibility, size: 18),
                SizedBox(width: 8),
                Text('Xem chi tiết')
              ])),
          const PopupMenuItem(
              value: 'tracking',
              child: Row(children: [
                Icon(Icons.local_shipping, size: 18),
                SizedBox(width: 8),
                Text('Cập nhật vận đơn')
              ])),
          const PopupMenuItem(
              value: 'delete',
              child: Row(children: [
                Icon(Icons.delete, size: 18, color: Colors.red),
                SizedBox(width: 8),
                Text('Xóa', style: TextStyle(color: Colors.red))
              ])),
        ],
      ),
    );
  }
}

// ==================== ORDER DETAIL MODAL ====================

class _OrderDetailModal extends StatelessWidget {
  final AdminOrder order;
  final VoidCallback onClose;
  final Function(String) onUpdateStatus;

  const _OrderDetailModal({
    required this.order,
    required this.onClose,
    required this.onUpdateStatus,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: 600,
        constraints:
            BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF3B82F6).withValues(alpha: 0.1),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.receipt_long, color: Color(0xFF3B82F6)),
                  const SizedBox(width: 12),
                  Text(
                    'Đơn hàng #${order.id}',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  IconButton(icon: const Icon(Icons.close), onPressed: onClose),
                ],
              ),
            ),

            // Content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Customer Info
                    _buildInfoCard('Thông tin khách hàng', [
                      _InfoRow(Icons.email, 'Email', order.email),
                      _InfoRow(Icons.phone, 'SĐT', order.phone),
                      _InfoRow(Icons.location_on, 'Địa chỉ', order.address),
                    ]),
                    const SizedBox(height: 16),

                    // Order Info
                    _buildOrderInfoCard(),
                    const SizedBox(height: 16),

                    // Summary
                    _buildSummaryCard(),
                    const SizedBox(height: 16),

                    // Products
                    if (order.items.isNotEmpty) _buildProductsList(),
                  ],
                ),
              ),
            ),

            // Close button
            Container(
              padding: const EdgeInsets.all(16),
              child: ElevatedButton(
                onPressed: onClose,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3B82F6),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 48),
                ),
                child: const Text('Đóng'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildOrderInfoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Thông tin đơn hàng',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 12),
          _InfoRow(Icons.calendar_today, 'Ngày đặt',
              formatDateTime(order.createdAt)),
          Row(
            children: [
              const Icon(Icons.info_outline, size: 16, color: Colors.grey),
              const SizedBox(width: 8),
              const Text('Trạng thái: ', style: TextStyle(color: Colors.grey)),
              _buildStatusDropdown(),
            ],
          ),
          if (order.trackingOrder != null && order.trackingOrder!.isNotEmpty)
            _InfoRow(Icons.local_shipping, 'Mã vận đơn', order.trackingOrder!),
          if (order.couponCode != null && order.couponCode!.isNotEmpty)
            _InfoRow(Icons.local_offer, 'Mã giảm giá', order.couponCode!),
        ],
      ),
    );
  }

  Widget _buildStatusDropdown() {
    return DropdownButton<String>(
      value: order.status,
      isDense: true,
      underline: const SizedBox(),
      items: const [
        DropdownMenuItem(value: 'pending', child: Text('Chờ xử lý')),
        DropdownMenuItem(value: 'processing', child: Text('Đang xử lý')),
        DropdownMenuItem(value: 'shipped', child: Text('Đang giao')),
        DropdownMenuItem(value: 'delivered', child: Text('Đã giao')),
        DropdownMenuItem(value: 'cancelled', child: Text('Đã hủy')),
      ],
      onChanged: (value) {
        if (value != null && value != order.status) {
          onUpdateStatus(value);
        }
      },
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF3B82F6).withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border:
            Border.all(color: const Color(0xFF3B82F6).withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          _SummaryRow('Tạm tính', order.formattedSubtotal),
          _SummaryRow('Phí ship', order.formattedShippingFee),
          if (order.discountAmount > 0)
            _SummaryRow('Giảm giá', '-${order.formattedDiscount}',
                isDiscount: true),
          const Divider(),
          _SummaryRow('Tổng cộng', order.formattedTotal, isBold: true),
          if (order.notes != null && order.notes!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Ghi chú: ${order.notes}',
                style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontStyle: FontStyle.italic)),
          ],
        ],
      ),
    );
  }

  Widget _buildProductsList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Sản phẩm',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        const SizedBox(height: 12),
        ...order.items.map((item) => _ProductItem(item: item)),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Colors.grey),
          const SizedBox(width: 8),
          Text('$label: ', style: const TextStyle(color: Colors.grey)),
          Expanded(
              child: Text(value,
                  style: const TextStyle(fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final bool isDiscount;

  const _SummaryRow(this.label, this.value,
      {this.isBold = false, this.isDiscount = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
          Text(
            value,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: isDiscount
                  ? Colors.green
                  : (isBold ? const Color(0xFF3B82F6) : null),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductItem extends StatelessWidget {
  final OrderItem item;

  const _ProductItem({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: item.image != null
                ? Image.network(
                    ApiConstants.getImageUrl(item.image!),
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _buildPlaceholder(),
                  )
                : _buildPlaceholder(),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(
                  'SL: ${item.quantity} | ${item.size ?? ''} ${item.color ?? ''}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          Text(item.formattedTotalPrice,
              style: const TextStyle(
                  fontWeight: FontWeight.bold, color: Color(0xFF3B82F6))),
        ],
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      width: 60,
      height: 60,
      color: Colors.grey[200],
      child: Icon(Icons.image, color: Colors.grey[400]),
    );
  }
}
