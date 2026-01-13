import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';
import '../providers/coupon_provider.dart';
import '../providers/order_provider.dart';
import '../providers/auth_provider.dart';
import '../utils/constants.dart';
import 'package:url_launcher/url_launcher.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers cho các field nhập liệu
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _cityController = TextEditingController();
  final _districtController = TextEditingController();
  final _wardController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();
  final _couponController = TextEditingController();

  String _selectedPaymentMethod = 'cod';
  bool _isCalculatingShipping = false;
  bool _isProcessing = false;
  double _shippingFee = 30000;

  // Coupon state
  String _couponMessage = '';
  String _couponMessageType = ''; // 'success', 'error', 'info'

  @override
  void initState() {
    super.initState();
    _initializeUserData();
  }

  void _initializeUserData() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final user = authProvider.user;

    if (user != null) {
      // _fullNameController.text = user.username ?? user.email.split('@').first;
      _emailController.text = user.email;
      if (user.phone != null && user.phone!.isNotEmpty) {
        _phoneController.text = user.phone!;
      } else if (user.phoneNumber != null && user.phoneNumber!.isNotEmpty) {
        _phoneController.text = user.phoneNumber!;
      }
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _cityController.dispose();
    _districtController.dispose();
    _wardController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    _couponController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundGray,
      appBar: AppBar(
        title: const Text('Thanh toán'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        // Thêm nút back nếu không phải là tab chính
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Consumer<CartProvider>(
        builder: (context, cartProvider, child) {
          // Kiểm tra giỏ hàng trống
          if (cartProvider.cart.isEmpty) {
            return _buildEmptyCart();
          }

          return Form(
            key: _formKey,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildOrderSummary(),
                        const SizedBox(height: AppSpacing.lg),
                        _buildShippingInfoSection(),
                        const SizedBox(height: AppSpacing.lg),
                        _buildShippingButton(),
                        const SizedBox(height: AppSpacing.lg),
                        _buildCouponSection(),
                        const SizedBox(height: AppSpacing.lg),
                        _buildPaymentMethodSection(),
                        const SizedBox(height: AppSpacing.lg),
                        _buildNotesSection(),
                        // Thêm padding cho BottomNavBar của MainApp
                        const SizedBox(height: 100),
                      ],
                    ),
                  ),
                ),
                _buildCheckoutSummary(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyCart() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.shopping_cart_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          const Text(
            'Giỏ hàng trống',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Vui lòng thêm sản phẩm trước khi thanh toán',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            // Đã sửa màu sắc
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Tiếp tục mua sắm'),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderSummary() {
    return Consumer<CartProvider>(
      builder: (context, cartProvider, child) {
        return Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                // Đã sửa: Dùng withValues
                color: Colors.grey.withValues(alpha: 0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Đơn hàng của bạn',
                    style: TextStyle(
                      fontSize: AppFontSizes.lg,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${cartProvider.itemCount} sản phẩm',
                    style: const TextStyle(
                      fontSize: AppFontSizes.sm,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              ...cartProvider.cart
                  .map((item) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                item.image ?? '',
                                width: 64,
                                height: 64,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    width: 64,
                                    height: 64,
                                    color: Colors.grey[200],
                                    child: const Icon(Icons.image,
                                        color: Colors.grey),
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
                                      fontSize: AppFontSizes.sm,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Kích cỡ: ${item.size} | Màu: ${item.color}',
                                    style: TextStyle(
                                      fontSize: AppFontSizes.xs,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'SL: ${item.quantity}',
                                        style: const TextStyle(
                                          fontSize: AppFontSizes.sm,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      Text(
                                        item.formattedTotalPrice,
                                        style: const TextStyle(
                                          fontSize: AppFontSizes.sm,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ))
                  .toList(),
            ],
          ),
        );
      },
    );
  }

  // Section thông tin giao hàng
  Widget _buildShippingInfoSection() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            // Đã sửa: Dùng withValues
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
            'Thông tin đặt hàng',
            style: TextStyle(
              fontSize: AppFontSizes.lg,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const Divider(height: 24),

          // Row 1: Họ tên và Số điện thoại
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  controller: _fullNameController,
                  label: 'Họ tên',
                  hint: 'Nguyễn Văn A',
                  required: true,
                  keyboardType: TextInputType.name,
                  textCapitalization: TextCapitalization.words,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Vui lòng nhập họ tên';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTextField(
                  controller: _phoneController,
                  label: 'Số điện thoại',
                  hint: '0912345678',
                  required: true,
                  keyboardType: TextInputType.phone,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Vui lòng nhập SĐT';
                    }
                    final phoneRegex = RegExp(r'^(0|\+84)[3|5|7|8|9][0-9]{8}$');
                    if (!phoneRegex.hasMatch(value.trim())) {
                      return 'SĐT không hợp lệ';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Row 2: Email
          _buildTextField(
            controller: _emailController,
            label: 'Email',
            hint: 'example@email.com',
            required: true,
            keyboardType: TextInputType.emailAddress,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Vui lòng nhập email';
              }
              final emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
              if (!emailRegex.hasMatch(value.trim())) {
                return 'Email không hợp lệ';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Row 3: Tỉnh/Thành phố, Quận/Huyện, Phường/Xã
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  controller: _cityController,
                  label: 'Tỉnh/Thành phố',
                  hint: 'Hà Nội',
                  required: true,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Vui lòng nhập';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildTextField(
                  controller: _districtController,
                  label: 'Quận/Huyện',
                  hint: 'Cầu Giấy',
                  required: false,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildTextField(
                  controller: _wardController,
                  label: 'Phường/Xã',
                  hint: 'Dịch Vọng',
                  required: false,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Row 4: Địa chỉ chi tiết
          _buildTextField(
            controller: _addressController,
            label: 'Địa chỉ chi tiết',
            hint: 'Số nhà, tên đường...',
            required: true,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Vui lòng nhập địa chỉ';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  // Helper: Build TextField giống style web
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    bool required = false,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization textCapitalization = TextCapitalization.none,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: label,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w500,
            ),
            children: required
                ? const [
                    TextSpan(
                      text: ' *',
                      style: TextStyle(color: Colors.red),
                    ),
                  ]
                : null,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey[400]),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.primary, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.red),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.red, width: 2),
            ),
          ),
          validator: validator,
        ),
      ],
    );
  }

  // Nút tính phí vận chuyển
  Widget _buildShippingButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _isCalculatingShipping ? null : _calculateShippingFee,
        icon: _isCalculatingShipping
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white),
              )
            : const Icon(Icons.local_shipping_outlined),
        label: Text(
            _isCalculatingShipping ? 'Đang tính...' : 'Tính phí vận chuyển'),
        style: ElevatedButton.styleFrom(
          // Đã sửa màu sắc
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }

  Widget _buildCouponSection() {
    return Consumer<CouponProvider>(
      builder: (context, couponProvider, child) {
        return Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                // Đã sửa: Dùng withValues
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
                'Mã giảm giá',
                style: TextStyle(
                  fontSize: AppFontSizes.lg,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Nếu đã có mã giảm giá
              if (couponProvider.hasAppliedCoupon) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  // Đã sửa màu nền
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            text: 'Mã: ',
                            // Đã sửa màu text
                            style: const TextStyle(color: AppColors.primary),
                            children: [
                              TextSpan(
                                text: couponProvider.appliedCoupon?.code ?? '',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close,
                            color: AppColors.error, size: 20),
                        onPressed: () {
                          // Sử dụng đúng method: removeAppliedCoupon()
                          couponProvider.removeAppliedCoupon();
                          setState(() {
                            _couponMessage = 'Mã giảm giá đã được xóa';
                            _couponMessageType = 'info';
                          });
                        },
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                // Form nhập mã
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _couponController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          hintText: 'Nhập mã giảm giá',
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _applyCoupon,
                      style: ElevatedButton.styleFrom(
                        // Đã sửa màu sắc
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 14),
                      ),
                      child: const Text('Áp dụng'),
                    ),
                  ],
                ),
              ],

              // Hiển thị message
              if (_couponMessage.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  _couponMessage,
                  style: TextStyle(
                    fontSize: 13,
                    color: _couponMessageType == 'success'
                        ? AppColors.success
                        : _couponMessageType == 'info'
                            ? AppColors.info
                            : AppColors.error,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildPaymentMethodSection() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            // Đã sửa: Dùng withValues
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
            'Phương thức thanh toán',
            style: TextStyle(
              fontSize: AppFontSizes.lg,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const Divider(height: 24),
          _buildPaymentOption(
            value: 'cod',
            title: 'Thanh toán khi nhận hàng (COD)',
            subtitle: 'Trả tiền mặt khi giao hàng',
          ),
          _buildPaymentOption(
            value: 'momo',
            title: 'Thanh toán bằng MoMo',
            subtitle: 'Thanh toán trực tuyến qua ví MoMo',
          ),
          _buildPaymentOption(
            value: 'vnpay',
            title: 'Thanh toán bằng VNPay',
            subtitle: 'Thanh toán trực tuyến qua VNPay',
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentOption({
    required String value,
    required String title,
    required String subtitle,
  }) {
    final isSelected = _selectedPaymentMethod == value;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedPaymentMethod = value;
        });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? AppColors.primary : (Colors.grey[300]!),
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            // Custom Radio
            GestureDetector(
              onTap: () {
                setState(() {
                  _selectedPaymentMethod = value;
                });
              },
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? AppColors.primary : (Colors.grey[400]!),
                    width: 2,
                  ),
                ),
                child: isSelected
                    ? Center(
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.primary,
                          ),
                        ),
                      )
                    : null,
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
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

  Widget _buildNotesSection() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            // Đã sửa: Dùng withValues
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
            'Ghi chú đơn hàng',
            style: TextStyle(
              fontSize: AppFontSizes.lg,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _notesController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText:
                  'Ghi chú về đơn hàng, ví dụ: thời gian hoặc địa điểm giao hàng chi tiết hơn.',
              hintStyle: TextStyle(color: Colors.grey[400]),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckoutSummary() {
    return Consumer2<CartProvider, CouponProvider>(
      builder: (context, cartProvider, couponProvider, child) {
        final subtotal = cartProvider.subtotal;
        final discount = couponProvider.appliedDiscountAmount;
        final total = subtotal + _shippingFee - discount;

        // Bỏ const ở đây nếu bạn đang gặp lỗi const_with_non_const
        // vì nó chứa các giá trị runtime (subtotal, total, discount)
        return Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 8,
                offset: Offset(0, -2),
              ),
            ],
          ),
          child: Column(
            children: [
              _buildSummaryRow('Tạm tính:', _formatCurrency(subtotal)),
              _buildSummaryRow(
                  'Phí vận chuyển:', _formatCurrency(_shippingFee)),
              if (discount > 0)
                _buildSummaryRow(
                  'Giảm giá:',
                  '-${_formatCurrency(discount)}',
                  color: AppColors.success,
                ),
              const Divider(height: 16),
              _buildSummaryRow(
                'Tổng cộng:',
                _formatCurrency(total),
                isTotal: true,
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isProcessing ? null : _processCheckout,
                  style: ElevatedButton.styleFrom(
                    // Đã sửa màu sắc
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: _isProcessing
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          _getCheckoutButtonText(),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Bằng cách đặt hàng, bạn đồng ý với điều khoản dịch vụ và chính sách bảo mật của chúng tôi',
                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSummaryRow(String label, String value,
      {Color? color, bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isTotal ? 16 : 14,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              color: color ?? AppColors.textPrimary,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: isTotal ? 16 : 14,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.w600,
              color: color ??
                  (isTotal ? AppColors.primary : AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  // === HELPER METHODS ===

  String _formatCurrency(double amount) {
    return '${amount.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
        )} VNĐ';
  }

  String _getCheckoutButtonText() {
    switch (_selectedPaymentMethod) {
      case 'momo':
        return 'Thanh toán qua MoMo';
      case 'vnpay':
        return 'Thanh toán qua VNPay';
      default:
        return 'Đặt hàng';
    }
  }

  // Tính phí vận chuyển - sử dụng method có sẵn trong OrderProvider
  Future<void> _calculateShippingFee() async {
    final city = _cityController.text.trim();
    final address = _addressController.text.trim();

    if (city.isEmpty || address.isEmpty) {
      setState(() {
        _shippingFee = 30000;
      });
      _showMessage(
          'Vui lòng nhập tỉnh/thành phố và địa chỉ để tính phí vận chuyển chính xác',
          isError: true);
      return;
    }

    setState(() => _isCalculatingShipping = true);

    try {
      final orderProvider = Provider.of<OrderProvider>(context, listen: false);
      final cartProvider = Provider.of<CartProvider>(context, listen: false);

      // Sử dụng method calculateShippingFee có sẵn trong order_provider
      final fee = await orderProvider.calculateShippingFee(
        city: city,
        district: _districtController.text.trim().isEmpty
            ? 'Không xác định'
            : _districtController.text.trim(),
        ward: _wardController.text.trim().isEmpty
            ? 'Không xác định'
            : _wardController.text.trim(),
        address: address,
        orderValue: cartProvider.subtotal,
      );

      setState(() {
        _shippingFee = fee;
      });

      if (mounted) {
        _showMessage('Phí vận chuyển: ${_formatCurrency(_shippingFee)}',
            isError: false);
      }
    } catch (e) {
      debugPrint('[Checkout] Lỗi tính phí vận chuyển: $e');
      setState(() {
        _shippingFee = 30000;
      });
      if (mounted) {
        _showMessage(
            'Lỗi khi tính phí vận chuyển, sử dụng giá mặc định 30,000 VNĐ',
            isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _isCalculatingShipping = false);
      }
    }
  }

  // Áp dụng mã giảm giá
  Future<void> _applyCoupon() async {
    final code = _couponController.text.trim();
    if (code.isEmpty) {
      setState(() {
        _couponMessage = 'Vui lòng nhập mã giảm giá';
        _couponMessageType = 'error';
      });
      return;
    }

    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final couponProvider = Provider.of<CouponProvider>(context, listen: false);

    try {
      debugPrint(
          '[Checkout] Áp dụng mã giảm giá: $code, cartTotal: ${cartProvider.subtotal}');

      final result = await couponProvider.validateAndApplyCoupon(
        code.toUpperCase(),
        cartProvider.subtotal,
      );

      if (result.isValid) {
        _couponController.clear();
        setState(() {
          _couponMessage =
              'Mã giảm giá đã được áp dụng! Bạn tiết kiệm ${_formatCurrency(couponProvider.appliedDiscountAmount)}';
          _couponMessageType = 'success';
        });
      } else {
        setState(() {
          _couponMessage = result.message ?? 'Mã giảm giá không hợp lệ';
          _couponMessageType = 'error';
        });
      }
    } catch (e) {
      debugPrint('[Checkout] Lỗi áp mã giảm giá: $e');
      setState(() {
        _couponMessage = 'Lỗi khi kiểm tra mã giảm giá';
        _couponMessageType = 'error';
      });
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // Xử lý đặt hàng - sử dụng methods có sẵn trong order_provider
  Future<void> _processCheckout() async {
    // Validate form
    if (!_formKey.currentState!.validate()) {
      _showMessage('Vui lòng điền đầy đủ thông tin', isError: true);
      return;
    }

    setState(() => _isProcessing = true);

    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final couponProvider = Provider.of<CouponProvider>(context, listen: false);
    final orderProvider = Provider.of<OrderProvider>(context, listen: false);

    // Build full address - giống web
    final fullAddress =
        '${_addressController.text.trim()}, ${_wardController.text.trim()}, ${_districtController.text.trim()}, ${_cityController.text.trim()}';

    debugPrint('[Checkout] Gửi dữ liệu đặt hàng');
    debugPrint('[Checkout] Address: $fullAddress');
    debugPrint('[Checkout] Phone: ${_phoneController.text.trim()}');
    debugPrint('[Checkout] Email: ${_emailController.text.trim()}');
    debugPrint('[Checkout] Payment method: $_selectedPaymentMethod');

    // Chuẩn bị checkout data sử dụng method prepareCheckout có sẵn
    orderProvider.prepareCheckout(
      items: cartProvider.cart.map((item) => item.toJson()).toList(),
      subtotal: cartProvider.subtotal,
      address: fullAddress,
      phone: _phoneController.text.trim(),
      email: _emailController.text.trim(),
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      discountAmount: couponProvider.appliedDiscountAmount,
      couponCode: couponProvider.appliedCoupon?.code,
    );

    try {
      switch (_selectedPaymentMethod) {
        case 'cod':
          await _processCODOrder();
          break;
        case 'momo':
          await _processMomoPayment();
          break;
        case 'vnpay':
          await _processVnpayPayment();
          break;
      }
    } catch (e) {
      debugPrint('[Checkout] Lỗi đặt hàng: $e');
      if (mounted) {
        _showMessage('Lỗi khi đặt hàng, vui lòng thử lại', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _processCODOrder() async {
    final orderProvider = Provider.of<OrderProvider>(context, listen: false);
    final cartProvider = Provider.of<CartProvider>(context, listen: false);

    // Sử dụng method createOrder() đã được cập nhật logic
    final order = await orderProvider.createOrder();

    if (order != null && mounted) {
      await cartProvider.clearCart();

      _showMessage('Đặt hàng thành công!', isError: false);

      if (mounted) {
        // Kiểm tra mounted trước khi điều hướng
        Navigator.of(context)
            .pushReplacementNamed('/order-detail', arguments: order.id);
      }
    } else {
      // SỬA: Dùng errorMessage từ provider để hiển thị lỗi chính xác
      _showMessage(orderProvider.errorMessage ?? 'Không thể tạo đơn hàng',
          isError: true);
    }
  }

  Future<void> _processMomoPayment() async {
    final orderProvider = Provider.of<OrderProvider>(context, listen: false);

    // Sử dụng method createMomoPayment() có sẵn
    final paymentData = await orderProvider.createMomoPayment();

    if (paymentData != null && paymentData['payUrl'] != null) {
      final url = Uri.parse(paymentData['payUrl']);
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      }
    } else {
      // FIX: Đã xử lý lỗi use_build_context_synchronously bằng cách dùng _showMessage
      _showMessage('Không thể tạo thanh toán MoMo', isError: true);
    }
  }

  Future<void> _processVnpayPayment() async {
    final orderProvider = Provider.of<OrderProvider>(context, listen: false);

    // Sử dụng method createVnpayPayment() có sẵn
    final paymentData = await orderProvider.createVnpayPayment();

    if (paymentData != null &&
        (paymentData['vnpUrl'] != null || paymentData['paymentUrl'] != null)) {
      final urlString = paymentData['vnpUrl'] ?? paymentData['paymentUrl'];
      final url = Uri.parse(urlString);
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      }
    } else {
      // FIX: Đã xử lý lỗi use_build_context_synchronously bằng cách dùng _showMessage
      _showMessage('Không thể tạo thanh toán VNPay', isError: true);
    }
  }
}
