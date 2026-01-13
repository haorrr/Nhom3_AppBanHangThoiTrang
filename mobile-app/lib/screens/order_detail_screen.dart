import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/order_provider.dart';
import '../models/order.dart';
import '../utils/constants.dart';

class OrderDetailScreen extends StatefulWidget {
  final int orderId;

  const OrderDetailScreen({
    super.key,
    required this.orderId,
  });

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<OrderProvider>(context, listen: false)
          .getOrderById(widget.orderId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundGray,
      appBar: AppBar(
        title: Text('Đơn hàng #${widget.orderId}'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: Consumer<OrderProvider>(
        builder: (context, orderProvider, child) {
          if (orderProvider.isLoading && orderProvider.currentOrder == null) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          if (orderProvider.errorMessage != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 64,
                    color: AppColors.error,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    orderProvider.errorMessage!,
                    style: const TextStyle(
                      fontSize: AppFontSizes.md,
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ElevatedButton(
                    onPressed: () => orderProvider.getOrderById(widget.orderId),
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            );
          }

          final order = orderProvider.currentOrder;
          if (order == null) {
            return const Center(
              child: Text('Không tìm thấy đơn hàng'),
            );
          }

          // Thêm Padding dưới cùng để tránh bị che bởi BottomNavBar của các màn hình cha
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xxl),
            child: Column(
              children: [
                _buildOrderStatus(order),
                const SizedBox(height: AppSpacing.lg),
                _buildOrderInfo(order),
                const SizedBox(height: AppSpacing.lg),
                _buildShippingInfo(order),
                const SizedBox(height: AppSpacing.lg),
                _buildOrderItems(order),
                const SizedBox(height: AppSpacing.lg),
                _buildPriceBreakdown(order),
                const SizedBox(height: AppSpacing.lg),
                if (order.canBeCancelled) _buildActionButtons(order),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildOrderStatus(Order order) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'Trạng thái đơn hàng',
            style: TextStyle(
              fontSize: AppFontSizes.lg,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildStatusTimeline(order),
          const SizedBox(height: AppSpacing.md),
          _buildStatusCard(order),
        ],
      ),
    );
  }

  Widget _buildStatusTimeline(Order order) {
    final steps = _getOrderSteps(order.status);

    return SizedBox(
      height: 120,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: steps.length,
        itemBuilder: (context, index) {
          final step = steps[index];
          final isLast = index == steps.length - 1;
          final stepColor = _getStatusColor(step['status'] as String);

          return Row(
            children: [
              Column(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: step['isCompleted']
                          ? (step['isActive']
                              ? stepColor
                              : stepColor.withValues(alpha: 0.5))
                          : Colors.grey[300],
                    ),
                    child: Icon(
                      step['icon'] as IconData,
                      color:
                          step['isCompleted'] ? Colors.white : Colors.grey[600],
                      size: 20,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    width: 80,
                    child: Text(
                      step['title'] as String,
                      style: TextStyle(
                        fontSize: AppFontSizes.xs,
                        fontWeight: step['isActive']
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: step['isCompleted']
                            ? AppColors.textPrimary
                            : Colors.grey[600],
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                    ),
                  ),
                ],
              ),
              if (!isLast)
                Container(
                  width: 30,
                  height: 2,
                  margin: const EdgeInsets.only(bottom: 60),
                  color: step['isCompleted'] ? stepColor : Colors.grey[300],
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatusCard(Order order) {
    Color statusColor = _getStatusColor(order.status);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.1),
        border: Border.all(color: statusColor),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            _getStatusIcon(order.status),
            color: statusColor,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.statusDisplay,
                  style: TextStyle(
                    fontSize: AppFontSizes.md,
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
                Text(
                  _getStatusDescription(order.status),
                  style: TextStyle(
                    fontSize: AppFontSizes.sm,
                    color: statusColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderInfo(Order order) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Thông tin đơn hàng',
            style: TextStyle(
              fontSize: AppFontSizes.lg,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _buildInfoRow('Mã đơn hàng', '#${order.id}'),
          _buildInfoRow('Ngày đặt', order.formattedCreatedAt),
          _buildInfoRow('Phương thức thanh toán', order.paymentMethodName),
          if (order.paymentStatus != null)
            _buildInfoRow('Trạng thái thanh toán', order.paymentStatusDisplay),
          if (order.trackingNumber != null)
            _buildInfoRow('Mã vận đơn', order.trackingNumber!),
          if (!order.isDelivered && !order.isCancelled)
            _buildInfoRow(
                'Dự kiến giao hàng', order.formattedEstimatedDelivery),
          if (order.notes != null && order.notes!.isNotEmpty)
            _buildInfoRow('Ghi chú', order.notes!),
        ],
      ),
    );
  }

  Widget _buildShippingInfo(Order order) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Thông tin giao hàng',
            style: TextStyle(
              fontSize: AppFontSizes.lg,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _buildInfoRow('Địa chỉ', order.fullAddress),
          if (order.phone != null && order.phone!.isNotEmpty)
            _buildInfoRow('Số điện thoại', order.phone!),
          if (order.email != null && order.email!.isNotEmpty)
            _buildInfoRow('Email', order.email!),
          if (order.trackingNumber != null)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Theo dõi đơn hàng',
                  style: TextStyle(
                    fontSize: AppFontSizes.sm,
                    color: AppColors.textSecondary,
                  ),
                ),
                TextButton(
                  onPressed: () => _trackOrder(order.trackingNumber!),
                  child: const Text('Xem chi tiết'),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildOrderItems(Order order) {
    if (order.items.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withValues(alpha: 0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Text('Không có sản phẩm trong đơn hàng này.'),
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sản phẩm (${order.itemCount})',
            style: const TextStyle(
              fontSize: AppFontSizes.lg,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ...order.items.map((item) => _buildOrderItem(item)),
        ],
      ),
    );
  }

  Widget _buildOrderItem(OrderItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              item.image ?? '',
              width: 60,
              height: 60,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  width: 60,
                  height: 60,
                  color: AppColors.backgroundGray,
                  child: const Icon(
                    Icons.image,
                    color: AppColors.textLight,
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontSize: AppFontSizes.md,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                if (item.size != null || item.color != null)
                  Text(
                    '${item.size ?? ''} ${item.color ?? ''}'.trim(),
                    style: const TextStyle(
                      fontSize: AppFontSizes.sm,
                      color: AppColors.textSecondary,
                    ),
                  ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      item.formattedPrice,
                      style: const TextStyle(
                        fontSize: AppFontSizes.sm,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                    Text(
                      'x${item.quantity}',
                      style: const TextStyle(
                        fontSize: AppFontSizes.sm,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            item.formattedTotalPrice,
            style: const TextStyle(
              fontSize: AppFontSizes.md,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceBreakdown(Order order) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Chi tiết thanh toán',
            style: TextStyle(
              fontSize: AppFontSizes.lg,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _buildPriceRow('Tạm tính', order.formattedSubtotal),
          if (order.shippingFee != null)
            _buildPriceRow('Phí vận chuyển', order.formattedShippingFee),
          if (order.discountAmount != null && order.discountAmount! > 0) ...[
            _buildPriceRow(
              'Giảm giá${order.couponCode != null ? ' (${order.couponCode})' : ''}',
              '-${order.formattedDiscountAmount}',
              color: AppColors.success,
            ),
          ],
          const Divider(thickness: 1, height: 32),
          _buildPriceRow(
            'Tổng cộng',
            order.formattedTotal,
            isTotal: true,
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(Order order) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          if (order.canBeCancelled) ...[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => _cancelOrder(order),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                ),
                child: const Text(
                  'Hủy đơn hàng',
                  style: TextStyle(
                    fontSize: AppFontSizes.md,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => _contactSupport(),
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md)),
              child: const Text(
                'Liên hệ hỗ trợ',
                style: TextStyle(
                  fontSize: AppFontSizes.md,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // FIX: Sửa lỗi const_with_non_constant_argument
  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            // REMOVE const here
            width: 120,
            child: Text(
              label, // Non-constant value
              style: const TextStyle(
                // Keep const here
                fontSize: AppFontSizes.sm,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: AppFontSizes.sm,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceRow(String label, String value,
      {Color? color, bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isTotal ? AppFontSizes.md : AppFontSizes.sm,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              color: color ?? AppColors.textPrimary,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: isTotal ? AppFontSizes.md : AppFontSizes.sm,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.w600,
              color: color ??
                  (isTotal ? AppColors.primary : AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  // Helper methods
  List<Map<String, dynamic>> _getOrderSteps(String currentStatus) {
    final statuses = ['pending', 'processing', 'shipped', 'delivered'];
    final currentIndex = statuses.indexOf(currentStatus.toLowerCase());

    final steps = [
      {
        'title': 'Đặt hàng',
        'icon': Icons.shopping_cart,
        'isCompleted': currentIndex >= 0,
        'isActive': currentIndex == 0,
        'status': 'pending',
      },
      {
        'title': 'Chuẩn bị',
        'icon': Icons.inventory,
        'isCompleted': currentIndex >= 1,
        'isActive': currentIndex == 1,
        'status': 'processing',
      },
      {
        'title': 'Đang giao',
        'icon': Icons.local_shipping,
        'isCompleted': currentIndex >= 2,
        'isActive': currentIndex == 2,
        'status': 'shipped',
      },
      {
        'title': 'Đã giao',
        'icon': Icons.check_circle,
        'isCompleted': currentIndex >= 3,
        'isActive': currentIndex == 3,
        'status': 'delivered',
      },
    ];

    return steps;
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return AppColors.warning;
      case 'processing':
        return AppColors.info;
      case 'shipped':
        return AppColors.primaryLight;
      case 'delivered':
        return AppColors.success;
      case 'cancelled':
        return AppColors.error;
      default:
        return AppColors.textLight;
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

  String _getStatusDescription(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Đơn hàng đang chờ xử lý';
      case 'processing':
        return 'Đang chuẩn bị sản phẩm';
      case 'shipped':
        return 'Đơn hàng đang được giao đến bạn';
      case 'delivered':
        return 'Đơn hàng đã được giao thành công';
      case 'cancelled':
        return 'Đơn hàng đã bị hủy';
      default:
        return 'Trạng thái không xác định';
    }
  }

  // FIX: Sửa lỗi use_build_context_synchronously
  Future<void> _cancelOrder(Order order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Xác nhận hủy đơn hàng'),
          content: Text(
              'Bạn có chắc chắn muốn hủy đơn hàng #${order.id}?\n\nHành động này không thể hoàn tác.'),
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
      // Cần check mounted trước khi sử dụng Provider.of
      if (!mounted) return;

      final orderProvider = Provider.of<OrderProvider>(context, listen: false);
      final success = await orderProvider.cancelOrder(order.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(success
                ? 'Đã hủy đơn hàng thành công'
                : orderProvider.errorMessage ?? 'Không thể hủy đơn hàng'),
            backgroundColor: success ? AppColors.success : AppColors.error,
          ),
        );

        if (success) {
          // GUARD: Check mounted trước khi gọi hàm dùng context
          if (mounted) {
            orderProvider.getOrderById(widget.orderId);
          }
        }
      }
    }
  }

  Future<void> _trackOrder(String trackingNumber) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
    );

    try {
      // Cần check mounted trước khi sử dụng Provider.of
      if (!mounted) {
        // Đảm bảo dialog được đóng nếu không mounted
        Navigator.of(context).pop();
        return;
      }

      final orderProvider = Provider.of<OrderProvider>(context, listen: false);
      final shippingStatus =
          await orderProvider.getShippingStatus(trackingNumber);

      if (mounted) {
        Navigator.of(context).pop();

        if (shippingStatus != null) {
          _showShippingStatusDialog(shippingStatus);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Không thể lấy thông tin vận chuyển'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _showShippingStatusDialog(Map<String, dynamic> shippingStatus) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Thông tin vận chuyển'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  'Trạng thái: ${shippingStatus['status'] ?? 'Không xác định'}'),
              const SizedBox(height: 8),
              Text(
                  'Mô tả: ${shippingStatus['description'] ?? 'Không có thông tin'}'),
              const SizedBox(height: 8),
              if (shippingStatus['updated_date'] != null)
                Text('Cập nhật: ${shippingStatus['updated_date']}'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Đóng'),
            ),
          ],
        );
      },
    );
  }

  void _contactSupport() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Liên hệ hỗ trợ'),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Bạn có thể liên hệ với chúng tôi qua:'),
              SizedBox(height: AppSpacing.sm),
              Text('📞 Hotline: 1900-1234'),
              Text('📧 Email: support@thoitrangxyz.com'),
              Text('💬 Chat: Trong ứng dụng'),
              Text('🕒 Thời gian: 8:00 - 22:00 hàng ngày'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Đóng'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                // Navigate to chat support
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Chat ngay'),
            ),
          ],
        );
      },
    );
  }
}
