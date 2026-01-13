import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/admin_provider.dart';
import '../../models/category.dart' as models;
import '../../widgets/admin_layout.dart';

// Type alias để tránh conflict
typedef AppCategory = models.Category;

/// ManageCategoriesScreen - Quản lý danh mục sản phẩm
class ManageCategoriesScreen extends StatefulWidget {
  const ManageCategoriesScreen({super.key});

  @override
  State<ManageCategoriesScreen> createState() => _ManageCategoriesScreenState();
}

class _ManageCategoriesScreenState extends State<ManageCategoriesScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();

  String _searchQuery = '';
  String _viewMode = 'grid';
  bool _isRefreshing = false;

  int? _editingCategoryId;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCategories();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    final adminProvider = Provider.of<AdminProvider>(context, listen: false);
    await adminProvider.fetchCategories();
  }

  Future<void> _refreshCategories() async {
    setState(() => _isRefreshing = true);
    await _loadCategories();
    if (mounted) {
      setState(() => _isRefreshing = false);
    }
  }

  List<AppCategory> _getFilteredCategories(List<AppCategory> categories) {
    if (_searchQuery.isEmpty) return categories;
    return categories.where((cat) {
      return cat.name.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();
  }

  void _showCategoryModal({AppCategory? category}) {
    _isEditing = category != null;
    _editingCategoryId = category?.id;
    _nameController.text = category?.name ?? '';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _CategoryModal(
        isEditing: _isEditing,
        nameController: _nameController,
        onSave: _handleSaveCategory,
        onCancel: () {
          Navigator.pop(context);
          _resetForm();
        },
      ),
    );
  }

  Future<void> _handleSaveCategory() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng nhập tên danh mục'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final adminProvider = Provider.of<AdminProvider>(context, listen: false);
    bool success;

    if (_isEditing && _editingCategoryId != null) {
      success = await adminProvider.updateCategory(_editingCategoryId!, name);
    } else {
      success = await adminProvider.createCategory(name);
    }

    if (mounted) {
      Navigator.pop(context);
      _resetForm();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success
              ? (_isEditing ? 'Đã cập nhật danh mục' : 'Đã tạo danh mục mới')
              : 'Có lỗi xảy ra'),
          backgroundColor: success ? Colors.green : Colors.red,
        ),
      );
    }
  }

  void _resetForm() {
    _nameController.clear();
    _editingCategoryId = null;
    _isEditing = false;
  }

  void _showDeleteConfirmation(AppCategory category) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 28),
            SizedBox(width: 12),
            Text('Xác nhận xóa'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Bạn có chắc muốn xóa danh mục "${category.name}"?'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                // Sử dụng màu cố định thay vì hàm withAlpha
                color: const Color(0x19FF9800), // Orange 10% opacity
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.orange, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Các sản phẩm thuộc danh mục này sẽ không còn danh mục',
                      style: TextStyle(fontSize: 13, color: Colors.orange),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => _handleDeleteCategory(category),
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

  Future<void> _handleDeleteCategory(AppCategory category) async {
    Navigator.pop(context);

    final adminProvider = Provider.of<AdminProvider>(context, listen: false);
    final success = await adminProvider.deleteCategory(category.id);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'Đã xóa danh mục' : 'Không thể xóa danh mục'),
          backgroundColor: success ? Colors.green : Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 768;

    return AdminLayout(
      title: 'Quản Lý Danh Mục',
      actions: [
        ElevatedButton.icon(
          onPressed: () => _showCategoryModal(),
          icon: const Icon(Icons.add, size: 18, color: Colors.white),
          label:
              const Text('Tạo Danh Mục', style: TextStyle(color: Colors.white)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF6366F1),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
        ),
      ],
      child: Consumer<AdminProvider>(
        builder: (context, adminProvider, child) {
          // Cast to correct type
          final List<AppCategory> allCategories =
              adminProvider.categories.cast<AppCategory>();
          final List<AppCategory> filteredCategories =
              _getFilteredCategories(allCategories);

          return RefreshIndicator(
            onRefresh: _refreshCategories,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.all(isMobile ? 16 : 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Stats Cards
                  _buildStatsCards(allCategories, isMobile),

                  SizedBox(height: isMobile ? 16 : 24),

                  // Search & Filters
                  _buildFilters(isMobile),

                  SizedBox(height: isMobile ? 16 : 24),

                  // Categories Section
                  _buildCategoriesSection(adminProvider, filteredCategories),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatsCards(List<AppCategory> categories, bool isMobile) {
    final totalCategories = categories.length;
    final recentCategories = categories.where((c) {
      final createdAt = c.createdAt;
      if (createdAt == null) return false;
      final oneWeekAgo = DateTime.now().subtract(const Duration(days: 7));
      return createdAt.isAfter(oneWeekAgo);
    }).length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 800 ? 4 : 2;
        // Đảm bảo tỷ lệ là 1.0 (vuông) trên mobile để tránh tràn
        final aspectRatio = isMobile ? 1.0 : 2.2;

        return GridView.count(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: aspectRatio, // Điều chỉnh tỷ lệ
          children: [
            _StatCard(
              icon: Icons.folder_outlined,
              title: 'Tổng danh mục',
              value: totalCategories.toString(),
              color: const Color(0xFF6366F1),
            ),
            _StatCard(
              icon: Icons.create_new_folder_outlined,
              title: 'Tạo tuần này',
              value: recentCategories.toString(),
              color: const Color(0xFF10B981),
            ),
            _StatCard(
              icon: Icons.inventory_2_outlined,
              title: 'Đang sử dụng',
              value: totalCategories.toString(),
              color: const Color(0xFF3B82F6),
            ),
            const _StatCard(
              icon: Icons.local_offer_outlined,
              title: 'Trung bình',
              value: '12',
              color: Color(0xFF8B5CF6),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFilters(bool isMobile) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        // Sử dụng màu cố định
        border:
            Border.all(color: const Color(0x199E9E9E)), // Màu xám 10% opacity
        boxShadow: [
          BoxShadow(
            // Sử dụng màu cố định
            color: const Color(0x0A000000), // Màu đen 4% opacity
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Search field chiếm hết chiều rộng
                SizedBox(
                  width: double.infinity,
                  child: _buildSearchField(),
                ),
                const SizedBox(height: 16),
                // Các nút View Mode và Refresh
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildViewModeToggle(),
                    _buildRefreshButton(),
                  ],
                ),
              ],
            )
          : Row(
              children: [
                // Search
                Expanded(
                  child: SizedBox(
                    width: 300,
                    child: _buildSearchField(),
                  ),
                ),

                const SizedBox(width: 16),

                // View mode toggle
                _buildViewModeToggle(),

                const SizedBox(width: 16),

                // Refresh
                _buildRefreshButton(),
              ],
            ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (value) {
        setState(() => _searchQuery = value);
      },
      decoration: InputDecoration(
        hintText: 'Tìm kiếm danh mục...',
        prefixIcon: const Icon(Icons.search, color: Colors.grey),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, size: 18),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              )
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF6366F1), width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  Widget _buildViewModeToggle() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ViewModeButton(
            icon: Icons.grid_view,
            isSelected: _viewMode == 'grid',
            onTap: () => setState(() => _viewMode = 'grid'),
          ),
          _ViewModeButton(
            icon: Icons.view_list,
            isSelected: _viewMode == 'list',
            onTap: () => setState(() => _viewMode = 'list'),
          ),
        ],
      ),
    );
  }

  Widget _buildRefreshButton() {
    return IconButton(
      onPressed: _isRefreshing ? null : _refreshCategories,
      icon: _isRefreshing
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.refresh, color: Color(0xFF6366F1)),
      tooltip: 'Làm mới',
    );
  }

  Widget _buildCategoriesSection(
      AdminProvider adminProvider, List<AppCategory> categories) {
    if (adminProvider.isLoadingCategories) {
      return _buildLoadingState();
    }

    if (categories.isEmpty) {
      return _buildEmptyState();
    }

    if (_viewMode == 'grid') {
      return _buildGridView(categories);
    } else {
      return _buildListView(categories);
    }
  }

  Widget _buildLoadingState() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x199E9E9E)),
      ),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 1.5,
        ),
        itemCount: 6,
        itemBuilder: (context, index) => _buildSkeletonCard(),
      ),
    );
  }

  Widget _buildSkeletonCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            height: 16,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 12,
            width: 100,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(60),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x199E9E9E)),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _searchQuery.isNotEmpty
                  ? Icons.search_off
                  : Icons.folder_off_outlined,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isNotEmpty
                  ? 'Không tìm thấy danh mục'
                  : 'Chưa có danh mục nào',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _searchQuery.isNotEmpty
                  ? 'Thử tìm kiếm với từ khóa khác'
                  : 'Tạo danh mục đầu tiên ngay',
              style: TextStyle(color: Colors.grey[500]),
            ),
            if (_searchQuery.isEmpty) ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => _showCategoryModal(),
                icon: const Icon(Icons.add, color: Colors.white),
                label: const Text('Tạo Danh Mục',
                    style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6366F1),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildGridView(List<AppCategory> categories) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x199E9E9E)),
        boxShadow: [
          BoxShadow(
            color: const Color(0x0A000000),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final crossAxisCount = constraints.maxWidth > 1200
              ? 4
              : constraints.maxWidth > 800
                  ? 3
                  : 2;

          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              // Điều chỉnh tỷ lệ cho Grid Item để tránh tràn
              childAspectRatio: 1.2,
            ),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final category = categories[index];
              return _CategoryCard(
                category: category,
                onEdit: () => _showCategoryModal(category: category),
                onDelete: () => _showDeleteConfirmation(category),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildListView(List<AppCategory> categories) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x199E9E9E)),
        boxShadow: [
          BoxShadow(
            color: const Color(0x0A000000),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: categories.length,
        separatorBuilder: (context, index) => Divider(
          height: 1,
          color: Colors.grey[200],
        ),
        itemBuilder: (context, index) {
          final category = categories[index];
          return _CategoryListTile(
            category: category,
            onEdit: () => _showCategoryModal(category: category),
            onDelete: () => _showDeleteConfirmation(category),
          );
        },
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
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x199E9E9E)),
        boxShadow: [
          BoxShadow(
            color: const Color(0x0A000000),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              // Đã xóa withAlpha()
              color: const Color(
                  0x19FFFFFF), // Màu nền cố định (Trắng 10% opacity - sẽ được màu của thẻ)
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewModeButton extends StatelessWidget {
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _ViewModeButton({
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF6366F1) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 20,
          color: isSelected ? Colors.white : Colors.grey[600],
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final AppCategory category;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _CategoryCard({
    required this.category,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x199E9E9E)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  // Sử dụng const BoxDecoration
                  color: Color(0x196366F1), // Màu chính 10% opacity (Cố định)
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(10),
                    topRight: Radius.circular(10),
                    bottomLeft: Radius.circular(10),
                    bottomRight: Radius.circular(10),
                  ),
                ),
                child: const Icon(
                  Icons.folder,
                  color: Color(0xFF6366F1),
                  size: 20,
                ),
              ),
              const Spacer(),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') onEdit();
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 18, color: Colors.blue),
                        SizedBox(width: 8),
                        Text('Sửa'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, size: 18, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Xóa'),
                      ],
                    ),
                  ),
                ],
                icon: Icon(Icons.more_vert, color: Colors.grey[600], size: 20),
              ),
            ],
          ),
          const Spacer(),
          Text(
            category.name,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1F2937),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            '${category.productCount ?? 0} sản phẩm',
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryListTile extends StatelessWidget {
  final AppCategory category;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _CategoryListTile({
    required this.category,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: const BoxDecoration(
          // Sử dụng const BoxDecoration
          color: Color(0x196366F1), // Màu chính 10% opacity (Cố định)
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(10),
            topRight: Radius.circular(10),
            bottomLeft: Radius.circular(10),
            bottomRight: Radius.circular(10),
          ),
        ),
        child: const Icon(
          // Dòng 795 (sau khi đổi dòng) bị lỗi
          Icons.folder,
          color: Color(0xFF6366F1),
          size: 24,
        ),
      ),
      title: Text(
        category.name,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: Color(0xFF1F2937),
        ),
      ),
      subtitle: Text(
        '${category.productCount ?? 0} sản phẩm',
        style: TextStyle(color: Colors.grey[600], fontSize: 13),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.edit_outlined, color: Colors.blue),
            onPressed: onEdit,
            tooltip: 'Sửa',
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: onDelete,
            tooltip: 'Xóa',
          ),
        ],
      ),
    );
  }
}

class _CategoryModal extends StatelessWidget {
  final bool isEditing;
  final TextEditingController nameController;
  final VoidCallback onSave;
  final VoidCallback onCancel;

  const _CategoryModal({
    required this.isEditing,
    required this.nameController,
    required this.onSave,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: 400,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    // Sử dụng const BoxDecoration
                    color: Color(0x196366F1), // Màu chính 10% opacity (Cố định)
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(10),
                      topRight: Radius.circular(10),
                      bottomLeft: Radius.circular(10),
                      bottomRight: Radius.circular(10),
                    ),
                  ),
                  child: Icon(
                    isEditing ? Icons.edit : Icons.create_new_folder,
                    color: const Color(0xFF6366F1),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  isEditing ? 'Sửa Danh Mục' : 'Tạo Danh Mục Mới',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F2937),
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: onCancel,
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Name field
            const Text(
              'Tên danh mục *',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Color(0xFF374151),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: nameController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Nhập tên danh mục',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide:
                      const BorderSide(color: Color(0xFF6366F1), width: 2),
                ),
              ),
              onSubmitted: (_) => onSave(),
            ),

            const SizedBox(height: 24),

            // Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: onCancel,
                  child: const Text('Hủy'),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: onSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6366F1),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 12),
                  ),
                  child: Text(isEditing ? 'Cập nhật' : 'Tạo mới'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
