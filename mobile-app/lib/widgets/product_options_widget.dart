import 'package:flutter/material.dart';
import '../utils/constants.dart';

class ProductOptionsWidget extends StatelessWidget {
  final List<String> sizes;
  final List<String> colors;
  final String selectedSize;
  final String selectedColor;
  final int selectedQuantity;
  final int maxQuantity;
  final Function(String) onSizeChanged;
  final Function(String) onColorChanged;
  final Function(int) onQuantityChanged;

  const ProductOptionsWidget({
    super.key,
    required this.sizes,
    required this.colors,
    required this.selectedSize,
    required this.selectedColor,
    required this.selectedQuantity,
    required this.maxQuantity,
    required this.onSizeChanged,
    required this.onColorChanged,
    required this.onQuantityChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Size selection
          if (sizes.isNotEmpty) _buildSizeSelector(),

          // Color selection
          if (colors.isNotEmpty) _buildColorSelector(),

          // Quantity selection
          _buildQuantitySelector(),
        ],
      ),
    );
  }

  Widget _buildSizeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Kích thước',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: sizes.map((size) {
            final isSelected = size == selectedSize;

            return GestureDetector(
              onTap: () => onSizeChanged(size),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.white,
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.border,
                    width: isSelected ? 2 : 1,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  size,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight:
                        isSelected ? FontWeight.w600 : FontWeight.normal,
                    color: isSelected ? Colors.white : AppColors.textPrimary,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }

  Widget _buildColorSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Màu sắc',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: colors.map((color) {
            final isSelected = color == selectedColor;

            return GestureDetector(
              onTap: () => onColorChanged(color),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: _getColorFromName(color),
                      border: Border.all(
                        color:
                            isSelected ? AppColors.primary : AppColors.border,
                        width: isSelected ? 3 : 1,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: isSelected
                        ? const Icon(
                            Icons.check,
                            color: Colors.white,
                            size: 18,
                          )
                        : null,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    color,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.normal,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }

  Widget _buildQuantitySelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Số lượng',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const Spacer(),
            if (maxQuantity > 0)
              Text(
                'Còn lại: $maxQuantity',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            _buildQuantityButton(
              icon: Icons.remove,
              onPressed: selectedQuantity > 1
                  ? () => onQuantityChanged(selectedQuantity - 1)
                  : null,
            ),
            Container(
              width: 80,
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              margin: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                selectedQuantity.toString(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            _buildQuantityButton(
              icon: Icons.add,
              onPressed: selectedQuantity < maxQuantity
                  ? () => onQuantityChanged(selectedQuantity + 1)
                  : null,
            ),
            const SizedBox(width: AppSpacing.md),

            // Quick quantity buttons
            ...List.generate(3, (index) {
              final quickQuantity = (index + 2) * 5; // 10, 15, 20
              if (quickQuantity > maxQuantity) return const SizedBox();

              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: GestureDetector(
                  onTap: () => onQuantityChanged(quickQuantity),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selectedQuantity == quickQuantity
                          ? AppColors.primary.withValues(alpha: 0.1)
                          : AppColors.backgroundGray,
                      border: Border.all(
                        color: selectedQuantity == quickQuantity
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      quickQuantity.toString(),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: selectedQuantity == quickQuantity
                            ? FontWeight.w600
                            : FontWeight.normal,
                        color: selectedQuantity == quickQuantity
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        ),

        // Quantity warnings/info
        const SizedBox(height: AppSpacing.sm),
        _buildQuantityInfo(),
      ],
    );
  }

  Widget _buildQuantityButton({
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: onPressed != null ? AppColors.primary : AppColors.border,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(
          icon,
          color:
              onPressed != null ? AppColors.primary : AppColors.textSecondary,
          size: 20,
        ),
        constraints: const BoxConstraints(
          minWidth: 44,
          minHeight: 44,
        ),
        padding: EdgeInsets.zero,
      ),
    );
  }

  Widget _buildQuantityInfo() {
    if (selectedQuantity >= 10) {
      return const Row(
        children: [
          Icon(
            Icons.info_outline,
            size: 16,
            color: AppColors.info,
          ),
          SizedBox(width: 4),
          Expanded(
            child: Text(
              'Đơn hàng số lượng lớn có thể được giảm giá. Liên hệ để biết thêm chi tiết.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.info,
              ),
            ),
          ),
        ],
      );
    }

    if (selectedQuantity == maxQuantity && maxQuantity <= 5) {
      return const Row(
        children: [
          Icon(
            Icons.warning_amber_outlined,
            size: 16,
            color: AppColors.warning,
          ),
          SizedBox(width: 4),
          Expanded(
            child: Text(
              'Bạn đang chọn tất cả sản phẩm còn lại.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.warning,
              ),
            ),
          ),
        ],
      );
    }

    return const SizedBox();
  }

  Color _getColorFromName(String colorName) {
    final normalizedColor = colorName.toLowerCase().trim();

    switch (normalizedColor) {
      case 'đen':
      case 'black':
        return Colors.black;
      case 'trắng':
      case 'white':
        return Colors.white;
      case 'đỏ':
      case 'red':
        return Colors.red;
      case 'xanh lá':
      case 'xanh lá cây':
      case 'green':
        return Colors.green;
      case 'xanh dương':
      case 'xanh':
      case 'blue':
        return Colors.blue;
      case 'vàng':
      case 'yellow':
        return Colors.yellow;
      case 'cam':
      case 'orange':
        return Colors.orange;
      case 'tím':
      case 'purple':
        return Colors.purple;
      case 'hồng':
      case 'pink':
        return Colors.pink;
      case 'nâu':
      case 'brown':
        return Colors.brown;
      case 'xám':
      case 'grey':
      case 'gray':
        return Colors.grey;
      case 'navy':
      case 'xanh navy':
        return const Color(0xFF000080);
      case 'be':
      case 'beige':
        return const Color(0xFFF5F5DC);
      case 'kem':
      case 'cream':
        return const Color(0xFFFFFDD0);
      case 'kaki':
      case 'khaki':
        return const Color(0xFFF0E68C);
      default:
        // Tạo màu dựa trên hash của tên màu
        final hash = colorName.hashCode;
        return Color(0xFF000000 + (hash % 0x1000000));
    }
  }
}
