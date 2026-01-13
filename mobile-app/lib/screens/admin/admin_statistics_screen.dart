// admin_statistics_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/admin_provider.dart';
import '../../widgets/admin_layout.dart';
import '../../utils/constants.dart'; // Import AppColors

/// AdminStatisticsScreen - Trang thống kê tổng quan
class AdminStatisticsScreen extends StatefulWidget {
  const AdminStatisticsScreen({super.key});

  @override
  State<AdminStatisticsScreen> createState() => _AdminStatisticsScreenState();
}

class _AdminStatisticsScreenState extends State<AdminStatisticsScreen> {
  String _selectedTimeRange = 'all';
  String _revenueGroupBy = 'month';
  bool _isLoading = false;

  Map<String, dynamic> _dashboardStats = {};
  Map<String, dynamic> _revenueData = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadStatistics();
    });
  }

  Future<void> _loadStatistics() async {
    setState(() => _isLoading = true);

    try {
      final adminProvider = Provider.of<AdminProvider>(context, listen: false);

      final dashboardStats = await adminProvider.fetchDashboardStats(
          timeRange: _selectedTimeRange);
      final revenueData = await adminProvider.fetchRevenueStats(
        timeRange: _selectedTimeRange,
        groupBy: _revenueGroupBy,
      );

      if (mounted) {
        setState(() {
          _dashboardStats = dashboardStats ?? {};
          _revenueData = revenueData ?? {};
        });
      }
    } catch (e) {
      debugPrint('Error loading statistics: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminLayout(
      title: 'Thống Kê',
      actions: [
        IconButton(
          onPressed: _isLoading ? null : _loadStatistics,
          icon: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.refresh, color: Colors.white),
          tooltip: 'Làm mới',
        ),
      ],
      child: (_isLoading && _dashboardStats.isEmpty && _revenueData.isEmpty)
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadStatistics,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTimeRangeFilter(),
                    const SizedBox(height: 24),
                    _buildOverviewCards(),
                    const SizedBox(height: 24),
                    _buildRevenueSection(),
                    const SizedBox(height: 24),
                    _buildOrderStatusSection(),
                    const SizedBox(height: 24),
                    _buildAdditionalStats(),
                  ],
                ),
              ),
            ),
    );
  }

  // SỬA LỖI: Dùng AppColors
  Widget _buildTimeRangeFilter() {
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
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            const Icon(Icons.filter_list, color: AppColors.info), // Blue
            const SizedBox(width: 12),
            const Text(
              'Khoảng thời gian:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 16),
            _TimeRangeChip(
              label: 'Tất cả',
              isSelected: _selectedTimeRange == 'all',
              onTap: () => _onTimeRangeChanged('all'),
            ),
            const SizedBox(width: 8),
            _TimeRangeChip(
              label: '3 tháng',
              isSelected: _selectedTimeRange == '3m',
              onTap: () => _onTimeRangeChanged('3m'),
            ),
            const SizedBox(width: 8),
            _TimeRangeChip(
              label: '6 tháng',
              isSelected: _selectedTimeRange == '6m',
              onTap: () => _onTimeRangeChanged('6m'),
            ),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }

  void _onTimeRangeChanged(String timeRange) {
    setState(() => _selectedTimeRange = timeRange);
    _loadStatistics();
  }

  // SỬA LỖI: Dùng AppColors
  Widget _buildOverviewCards() {
    final int totalOrdersFromDashboard = _dashboardStats['totalOrders'] ?? 0;
    final totalRevenue = (_dashboardStats['totalRevenue'] ?? 0).toDouble();
    final customerCount = _dashboardStats['customerCount'] ?? 0;
    final avgOrderValue = (_dashboardStats['avgOrderValue'] ?? 0).toDouble();
    final newComments = _dashboardStats['newComments'] ?? 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 1000
            ? 5
            : constraints.maxWidth > 700
                ? 3
                : 2;

        return GridView.count(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: constraints.maxWidth < 600 ? 1.05 : 1.2,
          children: [
            _StatCard(
              icon: Icons.receipt_long,
              title: 'Tổng đơn hàng',
              value: _formatNumber(totalOrdersFromDashboard),
              color: AppColors.info,
              trend: '+12%',
              trendUp: true,
            ),
            _StatCard(
              icon: Icons.attach_money,
              title: 'Tổng doanh thu',
              value: _formatCurrency(totalRevenue),
              color: AppColors.success,
              trend: '+8%',
              trendUp: true,
            ),
            _StatCard(
              icon: Icons.people,
              title: 'Khách hàng',
              value: _formatNumber(customerCount),
              color: const Color(0xFF8B5CF6), // Purple
              trend: '+5%',
              trendUp: true,
            ),
            _StatCard(
              icon: Icons.shopping_cart,
              title: 'Giá trị TB/đơn',
              value: _formatCurrency(avgOrderValue),
              color: AppColors.warning,
              trend: '+3%',
              trendUp: true,
            ),
            _StatCard(
              icon: Icons.comment,
              title: 'Bình luận mới',
              value: _formatNumber(newComments),
              color: const Color(0xFFEC4899), // Pink
              trend: '+15%',
              trendUp: true,
            ),
          ],
        );
      },
    );
  }

  // SỬA LỖI: Dùng AppColors
  Widget _buildRevenueSection() {
    final revenueDataList = _revenueData['revenueData'] as List? ?? [];
    final totalRevenue = (_revenueData['totalRevenue'] ?? 0).toDouble();
    final totalOrders = _revenueData['totalOrders'] ?? 0;

    return Container(
      padding: const EdgeInsets.all(24),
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
          Row(
            children: [
              const Icon(Icons.trending_up, color: AppColors.info),
              const SizedBox(width: 12),
              Expanded(
      child: const Text(
        'Biểu đồ Doanh thu',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        overflow: TextOverflow.ellipsis, // Thêm cái này để hiện "..." nếu tên quá dài
        maxLines: 1, // Giữ trên 1 dòng
      ),
    ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _revenueGroupBy,
                    isDense: true,
                    items: const [
                      DropdownMenuItem(value: 'day', child: Text('Theo ngày')),
                      DropdownMenuItem(value: 'week', child: Text('Theo tuần')),
                      DropdownMenuItem(
                          value: 'month', child: Text('Theo tháng')),
                      DropdownMenuItem(value: 'year', child: Text('Theo năm')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _revenueGroupBy = value);
                        _loadStatistics();
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                'Tổng: ${_formatCurrency(totalRevenue)}',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(width: 24),
              Text(
                'Đơn hàng: $totalOrders',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Chart
          if (revenueDataList.isEmpty)
            const SizedBox(
              height: 300,
              child: Center(
                child: Text('Chưa có dữ liệu doanh thu'),
              ),
            )
          else
            SizedBox(
              height: 300,
              child: _RevenueBarChart(data: revenueDataList),
            ),
        ],
      ),
    );
  }

  // Tối ưu hóa bố cục biểu đồ tròn
  Widget _buildOrderStatusSection() {
    final orderStatusStats =
        _dashboardStats['orderStatusStats'] as Map<String, dynamic>? ?? {};
    final pending = orderStatusStats['pending'] ?? 0;
    final processing = orderStatusStats['processing'] ?? 0;
    final shipped = orderStatusStats['shipped'] ?? 0;
    final delivered = orderStatusStats['delivered'] ?? 0;
    final cancelled = orderStatusStats['cancelled'] ?? 0;

    final int total = (pending as int) +
        (processing as int) +
        (shipped as int) +
        (delivered as int) +
        (cancelled as int);

    return Container(
      padding: const EdgeInsets.all(24),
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
          const Row(
            children: [
              Icon(Icons.pie_chart, color: Color(0xFF8B5CF6)),
              SizedBox(width: 12),
              Text(
                'Trạng thái Đơn hàng',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (total == 0)
            const SizedBox(
              height: 200,
              child: Center(child: Text('Chưa có dữ liệu đơn hàng')),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final isNarrowScreen = constraints.maxWidth < 600;

                if (isNarrowScreen) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        height: 250,
                        width: double.infinity,
                        child: _OrderStatusPieChart(
                          pending: pending,
                          processing: processing,
                          shipped: shipped,
                          delivered: delivered,
                          cancelled: cancelled,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _StatusLegendItem(
                              color: Colors.orange,
                              label: 'Chờ xử lý',
                              value: pending,
                              percentage:
                                  total > 0 ? (pending / total * 100) : 0),
                          const SizedBox(height: 12),
                          _StatusLegendItem(
                              color: Colors.blue,
                              label: 'Đang xử lý',
                              value: processing,
                              percentage:
                                  total > 0 ? (processing / total * 100) : 0),
                          const SizedBox(height: 12),
                          _StatusLegendItem(
                              color: Colors.purple,
                              label: 'Đang giao',
                              value: shipped,
                              percentage:
                                  total > 0 ? (shipped / total * 100) : 0),
                          const SizedBox(height: 12),
                          _StatusLegendItem(
                              color: Colors.green,
                              label: 'Hoàn thành',
                              value: delivered,
                              percentage:
                                  total > 0 ? (delivered / total * 100) : 0),
                          const SizedBox(height: 12),
                          _StatusLegendItem(
                              color: Colors.red,
                              label: 'Đã hủy',
                              value: cancelled,
                              percentage:
                                  total > 0 ? (cancelled / total * 100) : 0),
                        ],
                      ),
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 250,
                        child: _OrderStatusPieChart(
                          pending: pending,
                          processing: processing,
                          shipped: shipped,
                          delivered: delivered,
                          cancelled: cancelled,
                        ),
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      flex: 1,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _StatusLegendItem(
                              color: Colors.orange,
                              label: 'Chờ xử lý',
                              value: pending,
                              percentage:
                                  total > 0 ? (pending / total * 100) : 0),
                          const SizedBox(height: 12),
                          _StatusLegendItem(
                              color: Colors.blue,
                              label: 'Đang xử lý',
                              value: processing,
                              percentage:
                                  total > 0 ? (processing / total * 100) : 0),
                          const SizedBox(height: 12),
                          _StatusLegendItem(
                              color: Colors.purple,
                              label: 'Đang giao',
                              value: shipped,
                              percentage:
                                  total > 0 ? (shipped / total * 100) : 0),
                          const SizedBox(height: 12),
                          _StatusLegendItem(
                              color: Colors.green,
                              label: 'Hoàn thành',
                              value: delivered,
                              percentage:
                                  total > 0 ? (delivered / total * 100) : 0),
                          const SizedBox(height: 12),
                          _StatusLegendItem(
                              color: Colors.red,
                              label: 'Đã hủy',
                              value: cancelled,
                              percentage:
                                  total > 0 ? (cancelled / total * 100) : 0),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

Widget _buildAdditionalStats() {
  final bestSellingProduct =
      _dashboardStats['bestSellingProduct'] as Map<String, dynamic>?;
  final monthlySales = _dashboardStats['monthlySales'] as List? ?? [];

  return LayoutBuilder(
    builder: (context, constraints) {
      // Nếu chiều rộng màn hình nhỏ hơn 600px, chuyển sang dùng Column
      bool isMobile = constraints.maxWidth < 600;

      // Widget nội dung bên trái (Best Seller)
      Widget bestSellerCard = Container(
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.star, color: AppColors.warning, size: 20),
                SizedBox(width: 8),
                Text(
                  'Best Seller',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (bestSellingProduct == null)
              const Text('Chưa có dữ liệu')
            else
              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: AppColors.backgroundGray,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.inventory_2,
                        color: AppColors.textSecondary, size: 24),
                  ),
                  const SizedBox(width: 12),
                  // Dùng Expanded để Column văn bản không đẩy Row ra ngoài
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bestSellingProduct['name']?.toString() ?? 'N/A',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.shopping_bag,
                                size: 14, color: AppColors.success),
                            const SizedBox(width: 4),
                            // Dùng Flexible cho text con để tránh overflow lần nữa
                            Flexible(
                              child: Text(
                                'Đã bán: ${bestSellingProduct['sold'] ?? 0}',
                                style: const TextStyle(
                                  color: AppColors.success,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
      );

      // Widget nội dung bên phải (Doanh số)
      Widget revenueCard = Container(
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.show_chart, color: AppColors.success, size: 20),
                SizedBox(width: 8),
                Text(
                  'Doanh số',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (monthlySales.isEmpty)
              const Text('Chưa có dữ liệu')
            else
              SizedBox(
                height: 120, // Giảm nhẹ chiều cao để cân đối trên mobile
                child: _MiniLineChart(data: monthlySales),
              ),
          ],
        ),
      );

      // Trả về Row hoặc Column tùy theo kích thước màn hình
      if (isMobile) {
        return Column(
          children: [
            bestSellerCard,
            const SizedBox(height: 16),
            revenueCard,
          ],
        );
      } else {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: bestSellerCard),
            const SizedBox(width: 20),
            Expanded(child: revenueCard),
          ],
        );
      }
    },
  );
}

  // Helper methods
  String _formatNumber(int number) {
    if (number >= 1000000) {
      return '${(number / 1000000).toStringAsFixed(1)}M';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    }
    return number.toString();
  }

  String _formatCurrency(double value) {
    if (value >= 1e9) {
      return '${(value / 1e9).toStringAsFixed(1)}B đ';
    } else if (value >= 1e6) {
      return '${(value / 1e6).toStringAsFixed(1)}M đ';
    } else if (value >= 1e3) {
      return '${(value / 1e3).toStringAsFixed(1)}K đ';
    }
    return '${value.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')} đ';
  }
}

// ==================== WIDGETS ====================

class _TimeRangeChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _TimeRangeChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.info
              : AppColors.borderLight, // Blue / Light Gray
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppColors.textPrimary,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

// SỬA LỖI: Dùng AppColors
class _StatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;
  final String? trend;
  final bool trendUp;

  const _StatCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
    this.trend,
    this.trendUp = true,
  });

  @override
  Widget build(BuildContext context) {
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              if (trend != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: (trendUp ? AppColors.success : AppColors.error)
                        .withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        trendUp ? Icons.trending_up : Icons.trending_down,
                        size: 14,
                        color: trendUp ? AppColors.success : AppColors.error,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        trend!,
                        style: TextStyle(
                          fontSize: 12,
                          color: trendUp ? AppColors.success : AppColors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// SỬA LỖI: Dùng AppColors
class _StatusLegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final int value;
  final double percentage;

  const _StatusLegendItem({
    required this.color,
    required this.label,
    required this.value,
    required this.percentage,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(color: AppColors.textSecondary),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '$value (${percentage.toStringAsFixed(1)}%)',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
      ],
    );
  }
}

// ==================== CUSTOM CHARTS ====================

class _RevenueBarChart extends StatelessWidget {
  final List data;

  const _RevenueBarChart({required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const Center(child: Text('Không có dữ liệu'));
    }
    // ... (logic Bar Chart giữ nguyên)
    double maxRevenue = 0;
    for (var item in data) {
      final revenue = (item['revenue'] as num? ?? 0).toDouble();
      if (revenue > maxRevenue) maxRevenue = revenue;
    }
    if (maxRevenue == 0) maxRevenue = 1;

    return LayoutBuilder(
      builder: (context, constraints) {
        const chartPadding = 60.0;
        final barWidth =
            (constraints.maxWidth - chartPadding) / data.length - 8;

        return Column(
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _YAxisLabels(
                      maxRevenue: maxRevenue, chartPadding: chartPadding),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: data.map((item) {
                        final revenue =
                            (item['revenue'] as num? ?? 0).toDouble();
                        final height = (revenue / maxRevenue) *
                            (constraints.maxHeight - 40);

                        return Tooltip(
                          message:
                              '${item['period']}: ${_formatCurrencyFull(revenue)}\n${item['orders'] ?? 0} đơn',
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Container(
                                width: barWidth.clamp(20, 50),
                                height:
                                    height.clamp(4, constraints.maxHeight - 40),
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                    colors: [
                                      AppColors.info, // Blue
                                      Color(0xFF60A5FA),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(4),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                SizedBox(width: chartPadding + 8),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: data.map((item) {
                      return SizedBox(
                        width: barWidth.clamp(20, 50),
                        child: Text(
                          item['period']?.toString() ?? '',
                          style: TextStyle(
                              fontSize: 10, color: AppColors.textSecondary),
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  String _formatCurrencyFull(double value) {
    return '${value.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')} đ';
  }
}

class _YAxisLabels extends StatelessWidget {
  final double maxRevenue;
  final double chartPadding;

  const _YAxisLabels({required this.maxRevenue, required this.chartPadding});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: chartPadding,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _YAxisLabel(value: maxRevenue),
          _YAxisLabel(value: maxRevenue * 0.75),
          _YAxisLabel(value: maxRevenue * 0.5),
          _YAxisLabel(value: maxRevenue * 0.25),
          Text('0',
              style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _YAxisLabel extends StatelessWidget {
  final double value;

  const _YAxisLabel({required this.value});

  String _formatAxisValue(double value) {
    if (value >= 1e9) return '${(value / 1e9).toStringAsFixed(0)}B';
    if (value >= 1e6) return '${(value / 1e6).toStringAsFixed(0)}M';
    if (value >= 1e3) return '${(value / 1e3).toStringAsFixed(0)}K';
    return value.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      _formatAxisValue(value),
      style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
    );
  }
}

class _OrderStatusPieChart extends StatelessWidget {
  final int pending;
  final int processing;
  final int shipped;
  final int delivered;
  final int cancelled;

  const _OrderStatusPieChart({
    required this.pending,
    required this.processing,
    required this.shipped,
    required this.delivered,
    required this.cancelled,
  });

  @override
  Widget build(BuildContext context) {
    final total = pending + processing + shipped + delivered + cancelled;
    if (total == 0) {
      return const Center(child: Text('Không có dữ liệu'));
    }

    return CustomPaint(
      painter: _PieChartPainter(
        values: [pending, processing, shipped, delivered, cancelled],
        colors: const [
          Colors.orange,
          Colors.blue,
          Colors.purple,
          Colors.green,
          Colors.red,
        ],
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              total.toString(),
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              'Tổng đơn',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PieChartPainter extends CustomPainter {
  final List<int> values;
  final List<Color> colors;

  const _PieChartPainter({required this.values, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius =
        (size.width < size.height ? size.width : size.height) / 2 - 10;
    final innerRadius = radius * 0.6;

    final total = values.fold<int>(0, (int sum, int v) => sum + v);
    if (total == 0) return;

    const double pi = 3.14159;
    double startAngle = -90 * pi / 180;

    for (int i = 0; i < values.length; i++) {
      if (values[i] == 0) continue;

      final sweepAngle = (values[i] / total) * 2 * pi;

      final paint = Paint()
        ..color = colors[i]
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius - innerRadius;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: (radius + innerRadius) / 2),
        startAngle,
        sweepAngle,
        false,
        paint,
      );

      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _MiniLineChart extends StatelessWidget {
  final List data;

  const _MiniLineChart({required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const Center(child: Text('Không có dữ liệu'));
    }

    return CustomPaint(
      painter: _LineChartPainter(data: data),
      child: Container(),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  final List data;

  _LineChartPainter({required this.data});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final values = <double>[];
    for (var item in data) {
      values.add((item['revenue'] as num? ?? 0).toDouble());
    }

    if (values.isEmpty) return;

    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final minValue = values.reduce((a, b) => a < b ? a : b);
    final range = maxValue - minValue;
    const padding = 20.0;
    final effectiveRange = range == 0 ? 1.0 : range;

    final chartWidth = size.width - padding * 2;
    final chartHeight = size.height - padding * 2;

    final gridPaint = Paint()
      ..color = Colors.grey.withValues(alpha: 0.2)
      ..strokeWidth = 1;

    for (int i = 0; i <= 4; i++) {
      final y = padding + (chartHeight / 4) * i;
      canvas.drawLine(
        Offset(padding, y),
        Offset(size.width - padding, y),
        gridPaint,
      );
    }

    final path = Path();
    final fillPath = Path();

    final points = <Offset>[];

    for (int i = 0; i < values.length; i++) {
      final x = padding + (chartWidth / (values.length - 1)) * i;
      final y = padding +
          chartHeight -
          ((values[i] - minValue) / effectiveRange) * chartHeight;
      points.add(Offset(x, y));
    }

    if (points.isNotEmpty) {
      path.moveTo(points[0].dx, points[0].dy);
      fillPath.moveTo(points[0].dx, size.height - padding);
      fillPath.lineTo(points[0].dx, points[0].dy);

      for (int i = 1; i < points.length; i++) {
        final p0 = i > 0 ? points[i - 1] : points[0];
        final p1 = points[i];

        final controlPoint1 = Offset(
          p0.dx + (p1.dx - p0.dx) / 2,
          p0.dy,
        );
        final controlPoint2 = Offset(
          p0.dx + (p1.dx - p0.dx) / 2,
          p1.dy,
        );

        path.cubicTo(
          controlPoint1.dx,
          controlPoint1.dy,
          controlPoint2.dx,
          controlPoint2.dy,
          p1.dx,
          p1.dy,
        );
        fillPath.cubicTo(
          controlPoint1.dx,
          controlPoint1.dy,
          controlPoint2.dx,
          controlPoint2.dy,
          p1.dx,
          p1.dy,
        );
      }

      fillPath.lineTo(points.last.dx, size.height - padding);
      fillPath.close();
    }

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.success.withValues(alpha: 0.3),
          AppColors.success.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = AppColors.success
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, linePaint);

    final pointPaint = Paint()
      ..color = AppColors.success
      ..style = PaintingStyle.fill;

    final pointBorderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    for (final point in points) {
      canvas.drawCircle(point, 6, pointBorderPaint);
      canvas.drawCircle(point, 4, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
