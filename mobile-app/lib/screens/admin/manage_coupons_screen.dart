import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/admin_provider.dart';
import '../../models/admin_models.dart';
import '../../widgets/admin_layout.dart';

/// ManageCouponsScreen - Quản lý mã giảm giá
class ManageCouponsScreen extends StatefulWidget {
  const ManageCouponsScreen({super.key});

  @override
  State<ManageCouponsScreen> createState() => _ManageCouponsScreenState();
}

class _ManageCouponsScreenState extends State<ManageCouponsScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCoupons();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCoupons() async {
    final adminProvider = Provider.of<AdminProvider>(context, listen: false);
    await adminProvider.fetchCoupons();
  }

  Future<void> _refreshCoupons() async {
    setState(() => _isRefreshing = true);
    await _loadCoupons();
    if (mounted) {
      setState(() => _isRefreshing = false);
    }
  }

  void _showCouponModal({AdminCoupon? coupon}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => _CouponFormModal(
        coupon: coupon,
        onSave: (data) async {
          Navigator.pop(dialogContext);
          final adminProvider =
              Provider.of<AdminProvider>(context, listen: false);
          final success = coupon != null
              ? await adminProvider.updateCoupon(coupon.id, data)
              : await adminProvider.createCoupon(data);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(success
                    ? (coupon != null
                        ? 'Cập nhật mã giảm giá thành công'
                        : 'Tạo mã giảm giá thành công')
                    : 'Có lỗi xảy ra'),
                backgroundColor: success ? Colors.green : Colors.red,
              ),
            );
          }
        },
        onCancel: () => Navigator.pop(dialogContext),
      ),
    );
  }

  void _showDeleteConfirmation(AdminCoupon coupon) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red, size: 28),
            SizedBox(width: 12),
            Text('Xác nhận xóa'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Bạn có chắc muốn xóa mã giảm giá "${coupon.code}"?'),
            const SizedBox(height: 8),
            const Text(
              'Hành động này không thể hoàn tác.',
              style: TextStyle(color: Colors.red, fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              final adminProvider =
                  Provider.of<AdminProvider>(context, listen: false);
              final success = await adminProvider.deleteCoupon(coupon.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content:
                        Text(success ? 'Đã xóa mã giảm giá' : 'Không thể xóa'),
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

  Color _getStatusColor(AdminCoupon coupon) {
    if (!coupon.isActive) return Colors.grey;
    if (coupon.isExpired) return Colors.red;
    if (coupon.isNotStarted) return Colors.orange;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    return AdminLayout(
      title: 'Quản Lý Mã Giảm Giá',
      actions: [
        ElevatedButton.icon(
          onPressed: () => _showCouponModal(),
          icon: const Icon(Icons.add, color: Colors.white, size: 20),
          label:
              const Text('Tạo Mã Mới', style: TextStyle(color: Colors.white)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF10B981),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      ],
      child: Consumer<AdminProvider>(
        builder: (context, adminProvider, child) {
          return RefreshIndicator(
            onRefresh: _refreshCoupons,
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
                  _buildCouponsList(adminProvider),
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
        final crossAxisCount = constraints.maxWidth > 800 ? 4 : 2;

        return GridView.count(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: constraints.maxWidth < 600 ? 1.3 : 1.5,
          children: [
            _StatCard(
              icon: Icons.local_offer,
              title: 'Tổng mã',
              value: adminProvider.coupons.length.toString(),
              color: const Color(0xFF3B82F6),
            ),
            _StatCard(
              icon: Icons.check_circle,
              title: 'Đang hoạt động',
              value: adminProvider.activeCoupons.toString(),
              color: Colors.green,
            ),
            _StatCard(
              icon: Icons.timer_off,
              title: 'Hết hạn',
              value: adminProvider.expiredCoupons.toString(),
              color: Colors.red,
            ),
            _StatCard(
              icon: Icons.workspace_premium,
              title: 'Dành cho VIP',
              value: adminProvider.coupons
                  .where((c) => c.isForVip)
                  .length
                  .toString(),
              color: Colors.purple,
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
              onChanged: (value) => adminProvider.setCouponSearchQuery(value),
              decoration: InputDecoration(
                hintText: 'Tìm theo mã...',
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
          ),
          _buildTypeDropdown(adminProvider),
          _buildStatusDropdown(adminProvider),
          IconButton(
            onPressed: _isRefreshing ? null : _refreshCoupons,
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

  Widget _buildTypeDropdown(AdminProvider adminProvider) {
    return SizedBox(
      width: 180,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'Loại giảm giá',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: adminProvider.couponTypeFilter,
            isExpanded: true,
            isDense: true,
            items: const [
              DropdownMenuItem(value: 'all', child: Text('Tất cả')),
              DropdownMenuItem(value: 'percentage', child: Text('Phần trăm')),
              DropdownMenuItem(value: 'fixed_amount', child: Text('Cố định')),
            ],
            onChanged: (value) {
              if (value != null) {
                adminProvider.setCouponTypeFilter(value);
              }
            },
          ),
        ),
      ),
    );
  }

  Widget _buildStatusDropdown(AdminProvider adminProvider) {
    return SizedBox(
      width: 180,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'Trạng thái',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: adminProvider.couponStatusFilter,
            isExpanded: true,
            isDense: true,
            items: const [
              DropdownMenuItem(value: 'all', child: Text('Tất cả')),
              DropdownMenuItem(value: 'active', child: Text('Hoạt động')),
              DropdownMenuItem(
                  value: 'inactive', child: Text('Không hoạt động')),
              DropdownMenuItem(value: 'expired', child: Text('Hết hạn')),
            ],
            onChanged: (value) {
              if (value != null) {
                adminProvider.setCouponStatusFilter(value);
              }
            },
          ),
        ),
      ),
    );
  }

  Widget _buildCouponsList(AdminProvider adminProvider) {
    if (adminProvider.isLoadingCoupons) {
      return _buildLoadingState();
    }

    final coupons = adminProvider.filteredCoupons;

    if (coupons.isEmpty) {
      return _buildEmptyState();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 1200
            ? 4
            : constraints.maxWidth > 900
                ? 3
                : constraints.maxWidth > 600
                    ? 2
                    : 1;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 1.1,
          ),
          itemCount: coupons.length,
          itemBuilder: (context, index) {
            final coupon = coupons[index];
            return _CouponCard(
              coupon: coupon,
              statusColor: _getStatusColor(coupon),
              onEdit: () => _showCouponModal(coupon: coupon),
              onDelete: () => _showDeleteConfirmation(coupon),
            );
          },
        );
      },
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
            Icon(Icons.local_offer_outlined, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Chưa có mã giảm giá nào',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _showCouponModal(),
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('Tạo mã mới',
                  style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3B82F6)),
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

class _CouponCard extends StatelessWidget {
  final AdminCoupon coupon;
  final Color statusColor;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _CouponCard({
    required this.coupon,
    required this.statusColor,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.local_offer,
                        color: Color(0xFF3B82F6), size: 16),
                    const SizedBox(width: 6),
                    Text(
                      coupon.code,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF3B82F6)),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  coupon.statusLabel,
                  style: TextStyle(
                      fontSize: 11,
                      color: statusColor,
                      fontWeight: FontWeight.w600),
                ),
              ),
              if (coupon.isForVip) ...[
                const SizedBox(width: 6),
                const Icon(Icons.workspace_premium,
                    color: Colors.purple, size: 18),
              ],
            ],
          ),
          const SizedBox(height: 12),

          // Discount value
          Row(
            children: [
              Icon(
                coupon.discountType == 'percentage'
                    ? Icons.percent
                    : Icons.attach_money,
                size: 16,
                color: Colors.grey,
              ),
              const SizedBox(width: 6),
              Text(
                'Giảm: ${coupon.formattedDiscountValue}',
                style:
                    const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Min purchase
          Row(
            children: [
              const Icon(Icons.shopping_cart, size: 14, color: Colors.grey),
              const SizedBox(width: 6),
              Text(
                'Tối thiểu: ${coupon.formattedMinPurchase}',
                style: TextStyle(fontSize: 12, color: Colors.grey[700]),
              ),
            ],
          ),

          // Max discount (if percentage)
          if (coupon.discountType == 'percentage' &&
              coupon.maxDiscountAmount != null) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.arrow_upward, size: 14, color: Colors.grey),
                const SizedBox(width: 6),
                Text(
                  'Tối đa: ${coupon.formattedMaxDiscount}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                ),
              ],
            ),
          ],

          const SizedBox(height: 8),

          // Usage
          Row(
            children: [
              const Icon(Icons.people, size: 14, color: Colors.grey),
              const SizedBox(width: 6),
              Text(
                'Đã dùng: ${coupon.usageText}',
                style: TextStyle(fontSize: 12, color: Colors.grey[700]),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Dates
          Row(
            children: [
              const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
              const SizedBox(width: 6),
              Text(
                '${formatDateShort(coupon.startDate)} - ${formatDateShort(coupon.expiryDate)}',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),

          const Spacer(),

          // Actions
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: onEdit,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.edit, size: 16, color: Colors.blue),
                        SizedBox(width: 6),
                        Text('Sửa',
                            style: TextStyle(
                                color: Colors.blue,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              InkWell(
                onTap: onDelete,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.delete, size: 18, color: Colors.red),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ==================== COUPON FORM MODAL ====================

class _CouponFormModal extends StatefulWidget {
  final AdminCoupon? coupon;
  final Function(Map<String, dynamic>) onSave;
  final VoidCallback onCancel;

  const _CouponFormModal({
    this.coupon,
    required this.onSave,
    required this.onCancel,
  });

  @override
  State<_CouponFormModal> createState() => _CouponFormModalState();
}

class _CouponFormModalState extends State<_CouponFormModal> {
  late TextEditingController _codeController;
  late TextEditingController _discountValueController;
  late TextEditingController _minPurchaseController;
  late TextEditingController _maxDiscountController;
  late TextEditingController _usageLimitController;

  String _discountType = 'percentage';
  DateTime _startDate = DateTime.now();
  DateTime _expiryDate = DateTime.now().add(const Duration(days: 30));
  bool _isActive = true;
  bool _isForVip = false;

  @override
  void initState() {
    super.initState();
    final coupon = widget.coupon;
    _codeController = TextEditingController(text: coupon?.code ?? '');
    _discountValueController = TextEditingController(
        text: coupon?.discountValue.toStringAsFixed(0) ?? '');
    _minPurchaseController = TextEditingController(
        text: coupon?.minPurchaseAmount.toStringAsFixed(0) ?? '0');
    _maxDiscountController = TextEditingController(
        text: coupon?.maxDiscountAmount?.toStringAsFixed(0) ?? '');
    _usageLimitController =
        TextEditingController(text: coupon?.usageLimit?.toString() ?? '');

    if (coupon != null) {
      _discountType = coupon.discountType;
      _startDate = coupon.startDate;
      _expiryDate = coupon.expiryDate;
      _isActive = coupon.isActive;
      _isForVip = coupon.isForVip;
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    _discountValueController.dispose();
    _minPurchaseController.dispose();
    _maxDiscountController.dispose();
    _usageLimitController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(bool isStartDate) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStartDate ? _startDate : _expiryDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );

    if (picked != null) {
      final time = await showTimePicker(
        context: context,
        initialTime:
            TimeOfDay.fromDateTime(isStartDate ? _startDate : _expiryDate),
      );

      setState(() {
        final dateTime = DateTime(
          picked.year,
          picked.month,
          picked.day,
          time?.hour ?? 0,
          time?.minute ?? 0,
        );
        if (isStartDate) {
          _startDate = dateTime;
        } else {
          _expiryDate = dateTime;
        }
      });
    }
  }

  void _handleSave() {
    if (_codeController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Vui lòng nhập mã giảm giá'),
            backgroundColor: Colors.orange),
      );
      return;
    }

    if (_discountValueController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Vui lòng nhập giá trị giảm'),
            backgroundColor: Colors.orange),
      );
      return;
    }

    final data = {
      'code': _codeController.text.toUpperCase(),
      'discount_type': _discountType,
      'discount_value': double.tryParse(_discountValueController.text) ?? 0,
      'min_purchase_amount': double.tryParse(_minPurchaseController.text) ?? 0,
      'max_discount_amount': _maxDiscountController.text.isNotEmpty
          ? double.tryParse(_maxDiscountController.text)
          : null,
      'start_date': _startDate.toIso8601String(),
      'expiry_date': _expiryDate.toIso8601String(),
      'usage_limit': _usageLimitController.text.isNotEmpty
          ? int.tryParse(_usageLimitController.text)
          : null,
      'is_active': _isActive,
      'is_for_vip': _isForVip,
    };

    widget.onSave(data);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.coupon != null;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: 500,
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
                  Icon(
                    isEditing ? Icons.edit : Icons.add_circle,
                    color: const Color(0xFF3B82F6),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    isEditing ? 'Chỉnh Sửa Mã Giảm Giá' : 'Tạo Mã Giảm Giá Mới',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: widget.onCancel),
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
                    // Row 1: Code & Type
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _codeController,
                            textCapitalization: TextCapitalization.characters,
                            decoration: InputDecoration(
                              labelText: 'Mã giảm giá *',
                              hintText: 'VD: SALE20',
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'Loại giảm giá',
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _discountType,
                                isExpanded: true,
                                items: const [
                                  DropdownMenuItem(
                                      value: 'percentage',
                                      child: Text('Phần trăm')),
                                  DropdownMenuItem(
                                      value: 'fixed_amount',
                                      child: Text('Số tiền cố định')),
                                ],
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() => _discountType = value);
                                  }
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Row 2: Discount value & Min purchase
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _discountValueController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly
                            ],
                            decoration: InputDecoration(
                              labelText: 'Giá trị giảm *',
                              suffixText:
                                  _discountType == 'percentage' ? '%' : 'đ',
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextField(
                            controller: _minPurchaseController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly
                            ],
                            decoration: InputDecoration(
                              labelText: 'Đơn tối thiểu',
                              suffixText: 'đ',
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Row 3: Max discount & Usage limit
                    Row(
                      children: [
                        if (_discountType == 'percentage')
                          Expanded(
                            child: TextField(
                              controller: _maxDiscountController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly
                              ],
                              decoration: InputDecoration(
                                labelText: 'Giảm tối đa',
                                suffixText: 'đ',
                                hintText: 'Để trống = không giới hạn',
                                border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          ),
                        if (_discountType == 'percentage')
                          const SizedBox(width: 16),
                        Expanded(
                          child: TextField(
                            controller: _usageLimitController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly
                            ],
                            decoration: InputDecoration(
                              labelText: 'Giới hạn sử dụng',
                              hintText: 'Để trống = không giới hạn',
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Row 4: Dates
                    Wrap(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => _selectDate(true),
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'Ngày bắt đầu',
                                border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.calendar_today,
                                      size: 18, color: Colors.grey),
                                  const SizedBox(width: 8),
                                  Text(formatDateTime(_startDate)),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: InkWell(
                            onTap: () => _selectDate(false),
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'Ngày hết hạn',
                                border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.calendar_today,
                                      size: 18, color: Colors.grey),
                                  const SizedBox(width: 8),
                                  Text(formatDateTime(_expiryDate)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Checkboxes
                    Row(
                      children: [
                        Expanded(
                          child: CheckboxListTile(
                            value: _isActive,
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _isActive = value);
                              }
                            },
                            title: const Text('Kích hoạt'),
                            controlAffinity: ListTileControlAffinity.leading,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                        Expanded(
                          child: CheckboxListTile(
                            value: _isForVip,
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _isForVip = value);
                              }
                            },
                            title: const Row(
                              children: [
                                Icon(Icons.workspace_premium,
                                    color: Colors.purple, size: 18),
                                SizedBox(width: 4),
                                Text('Chỉ VIP'),
                              ],
                            ),
                            controlAffinity: ListTileControlAffinity.leading,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Actions
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius:
                    const BorderRadius.vertical(bottom: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: widget.onCancel,
                      child: const Text('Hủy'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _handleSave,
                      icon: Icon(isEditing ? Icons.save : Icons.add,
                          color: Colors.white),
                      label: Text(
                        isEditing ? 'Cập nhật' : 'Tạo mới',
                        style: const TextStyle(color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF3B82F6),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
