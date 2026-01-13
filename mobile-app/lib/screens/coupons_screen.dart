import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/coupon_provider.dart';
import '../providers/auth_provider.dart';
import '../models/coupon.dart';
import '../utils/constants.dart';

class CouponsScreen extends StatefulWidget {
  const CouponsScreen({super.key});

  @override
  State<CouponsScreen> createState() => _CouponsScreenState();
}

class _CouponsScreenState extends State<CouponsScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CouponProvider>(context, listen: false)
          .fetchAvailableCoupons();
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
    return Scaffold(
      backgroundColor: AppColors.backgroundGray,
      // Đảm bảo App Bar đồng bộ (thêm nút Drawer nếu cần dùng trong Drawer)
      appBar: AppBar(
        title: const Text('Mã giảm giá'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Tất cả'),
            Tab(text: 'Có thể dùng'),
            Tab(text: 'VIP'),
            Tab(text: 'Sắp hết hạn'),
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
          _buildCouponStats(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildCouponList('all'),
                _buildCouponList('valid'),
                _buildCouponList('vip'),
                _buildCouponList('expiring'),
              ],
            ),
          ),
        ],
      ),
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

  Widget _buildCouponStats() {
    return Consumer<CouponProvider>(
      builder: (context, couponProvider, child) {
        final stats = couponProvider.getCouponStatistics();

        // SỬA MÀU: Dùng màu theme (primary) và các màu chính (success, error)
        return Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          color: Colors.white,
          child: Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Tổng cộng',
                  '${stats['totalCoupons']}',
                  Icons.local_offer,
                  AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _buildStatCard(
                  'Có thể dùng',
                  '${stats['validCoupons']}',
                  Icons.verified,
                  AppColors.success,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _buildStatCard(
                  'Đã lấy',
                  '${stats['claimedCoupons']}',
                  Icons.redeem,
                  AppColors.warning,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _buildStatCard(
                  'Sắp hết hạn',
                  '${stats['expiringSoon']}',
                  Icons.schedule,
                  AppColors.error,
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

  Widget _buildCouponList(String filter) {
    return Consumer2<CouponProvider, AuthProvider>(
      builder: (context, couponProvider, authProvider, child) {
        if (couponProvider.isLoading &&
            couponProvider.availableCoupons.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (couponProvider.errorMessage != null) {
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
                  couponProvider.errorMessage!,
                  style: TextStyle(
                    fontSize: AppFontSizes.md,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.md),
                ElevatedButton(
                  onPressed: () => couponProvider.fetchAvailableCoupons(),
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          );
        }

        List<Coupon> filteredCoupons =
            _getFilteredCoupons(couponProvider, authProvider, filter);

        if (filteredCoupons.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.local_offer_outlined,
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
          onRefresh: () => couponProvider.refreshCoupons(),
          child: ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: filteredCoupons.length,
            itemBuilder: (context, index) {
              final coupon = filteredCoupons[index];
              return _buildCouponCard(coupon, couponProvider, authProvider);
            },
          ),
        );
      },
    );
  }

  Widget _buildCouponCard(
      Coupon coupon, CouponProvider couponProvider, AuthProvider authProvider) {
    final isClaimed = couponProvider.claimedCouponIds.contains(coupon.id);
    final canClaim = couponProvider.canClaimCoupon(coupon);
    final couponColor = _getCouponColor(coupon);

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          // SỬA MÀU: Gradient nền nhẹ nhàng, dùng màu coupon
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              couponColor.withValues(alpha: 0.05),
              Colors.white,
            ],
          ),
          border: Border.all(
              color: couponColor.withValues(alpha: 0.5),
              width: isClaimed ? 1.5 : 0.5),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCouponHeader(coupon),
              const SizedBox(height: AppSpacing.sm),
              _buildCouponInfo(coupon),
              const SizedBox(height: AppSpacing.sm),
              _buildCouponFooter(coupon, isClaimed, canClaim, couponProvider),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCouponHeader(Coupon coupon) {
    final couponColor = _getCouponColor(coupon);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Mã coupon
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: couponColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  coupon.code,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: AppFontSizes.sm,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              // Giá trị giảm
              Text(
                coupon.formattedDiscountValue,
                style: TextStyle(
                  fontSize: AppFontSizes.xl,
                  fontWeight: FontWeight.bold,
                  color: couponColor,
                ),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Thẻ VIP
            if (coupon.isForVip)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: AppColors.warning, // Vàng cho VIP
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'VIP',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: AppFontSizes.xs,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            const SizedBox(height: 4),
            // Giới hạn sử dụng
            if (coupon.hasUsageLimit)
              Text(
                '${coupon.remainingUses}/${coupon.usageLimit}',
                style: TextStyle(
                  fontSize: AppFontSizes.xs,
                  color: Colors.grey[600],
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildCouponInfo(Coupon coupon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Mô tả
        Text(
          coupon.discountDescription,
          style: const TextStyle(
            fontSize: AppFontSizes.md,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        // Đơn tối thiểu
        if (coupon.minPurchaseAmount > 0)
          Text(
            'Đơn tối thiểu: ${coupon.formattedMinPurchaseAmount}',
            style: TextStyle(
              fontSize: AppFontSizes.sm,
              color: Colors.grey[600],
            ),
          ),
        // Hết hạn
        Text(
          'Hết hạn: ${coupon.formattedExpiryDate}',
          style: TextStyle(
            fontSize: AppFontSizes.sm,
            color: Colors.grey[600],
          ),
        ),
        // Cảnh báo
        if (coupon.isExpiringSoon)
          Text(
            coupon.expiryWarning,
            style: const TextStyle(
              fontSize: AppFontSizes.sm,
              color: AppColors.error,
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    );
  }

  Widget _buildCouponFooter(Coupon coupon, bool isClaimed, bool canClaim,
      CouponProvider couponProvider) {
    final couponColor = _getCouponColor(coupon);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          coupon.statusDisplay,
          style: TextStyle(
            fontSize: AppFontSizes.sm,
            fontWeight: FontWeight.w500,
            color: _getCouponStatusColor(coupon),
          ),
        ),
        Row(
          children: [
            if (!isClaimed && canClaim) ...[
              // Nút Copy (Outline)
              OutlinedButton(
                onPressed: couponProvider.isLoading
                    ? null
                    : () => _copyCouponCode(coupon.code),
                style: OutlinedButton.styleFrom(
                  foregroundColor: couponColor,
                  side: BorderSide(color: couponColor),
                  minimumSize: const Size(60, 32),
                ),
                child: const Text(
                  'Copy',
                  style: TextStyle(fontSize: AppFontSizes.sm),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              // Nút Lấy mã (Elevated)
              ElevatedButton(
                onPressed: couponProvider.isLoading
                    ? null
                    : () => _claimCoupon(coupon, couponProvider),
                style: ElevatedButton.styleFrom(
                  backgroundColor: couponColor,
                  minimumSize: const Size(80, 32),
                ),
                child: couponProvider.isLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Lấy mã',
                        style: TextStyle(fontSize: AppFontSizes.sm),
                      ),
              ),
            ] else if (isClaimed) ...[
              // Đã lấy mã
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.1),
                  border: Border.all(color: AppColors.success),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check, color: AppColors.success, size: 16),
                    SizedBox(width: 4),
                    Text(
                      'Đã lấy',
                      style: TextStyle(
                        color: AppColors.success,
                        fontSize: AppFontSizes.sm,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              OutlinedButton(
                onPressed: () => _copyCouponCode(coupon.code),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary, // SỬA MÀU: Dùng primary
                  side: const BorderSide(color: AppColors.primary),
                  minimumSize: const Size(60, 32),
                ),
                child: const Text(
                  'Copy',
                  style: TextStyle(fontSize: AppFontSizes.sm),
                ),
              ),
            ] else ...[
              // Không thể dùng
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Không thể dùng',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: AppFontSizes.sm,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  // Helper methods
  List<Coupon> _getFilteredCoupons(
    CouponProvider couponProvider,
    AuthProvider authProvider,
    String filter,
  ) {
    List<Coupon> coupons;
    final user = authProvider.user;
    final isVipUser = user?.isVip ?? false;

    switch (filter) {
      case 'valid':
        coupons = couponProvider.validCoupons;
        break;
      case 'vip':
        coupons = couponProvider.vipCoupons;
        break;
      case 'expiring':
        coupons = couponProvider.expiringSoonCoupons;
        break;
      default:
        coupons = couponProvider.availableCoupons;
    }

    if (_searchQuery.isNotEmpty) {
      coupons = couponProvider.searchCoupons(_searchQuery);
    }

    // Filter by user VIP status
    return coupons.where((coupon) {
      if (coupon.isForVip && !isVipUser) return false;
      return true;
    }).toList();
  }

  Color _getCouponColor(Coupon coupon) {
    // SỬA MÀU: Dùng màu theme hoặc màu nổi bật
    if (coupon.discountType == 'percentage') {
      return AppColors.success; // Xanh lá cho phần trăm
    } else {
      return AppColors.info; // Xanh dương cho giá trị cố định
    }
  }

  Color _getCouponStatusColor(Coupon coupon) {
    if (!coupon.canBeUsed) return AppColors.error;
    if (coupon.isExpiringSoon) return AppColors.warning;
    return AppColors.success;
  }

  String _getEmptyStateMessage(String filter) {
    switch (filter) {
      case 'valid':
        return 'Không có mã giảm giá nào có thể sử dụng';
      case 'vip':
        return 'Không có mã giảm giá VIP nào';
      case 'expiring':
        return 'Không có mã giảm giá nào sắp hết hạn';
      default:
        return 'Chưa có mã giảm giá nào';
    }
  }

  void _showSearchDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Tìm kiếm mã giảm giá'),
          content: TextField(
            controller: _searchController,
            decoration: const InputDecoration(
              hintText: 'Nhập mã hoặc từ khóa...',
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

  Future<void> _claimCoupon(
      Coupon coupon, CouponProvider couponProvider) async {
    final success = await couponProvider.claimCoupon(coupon);

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đã lấy mã "${coupon.code}" thành công!'),
            backgroundColor: AppColors.success,
            action: SnackBarAction(
              label: 'Copy',
              textColor: Colors.white,
              onPressed: () => _copyCouponCode(coupon.code),
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                couponProvider.errorMessage ?? 'Không thể lấy mã giảm giá'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _copyCouponCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Đã copy mã "$code" vào clipboard'),
          backgroundColor: AppColors.success,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
}
