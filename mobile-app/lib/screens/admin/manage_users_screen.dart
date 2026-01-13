import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/admin_provider.dart';
import '../../models/admin_models.dart';
import '../../widgets/admin_layout.dart';

/// ManageUsersScreen - Quản lý người dùng
class ManageUsersScreen extends StatefulWidget {
  const ManageUsersScreen({super.key});

  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _viewMode = 'grid';
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadUsers();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    final adminProvider = Provider.of<AdminProvider>(context, listen: false);
    await adminProvider.fetchUsers();
  }

  Future<void> _refreshUsers() async {
    setState(() => _isRefreshing = true);
    await _loadUsers();
    if (mounted) {
      setState(() => _isRefreshing = false);
    }
  }

  void _showEditUserModal(AdminUser user) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => _EditUserModal(
        user: user,
        onSave: (username, email, role) async {
          Navigator.pop(dialogContext);
          final adminProvider =
              Provider.of<AdminProvider>(context, listen: false);
          final success = await adminProvider.updateUser(user.id, {
            'username': username,
            'email': email,
            'role': role,
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(success
                    ? 'Cập nhật người dùng thành công'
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

  void _showLockUserModal(AdminUser user) {
    showDialog(
      context: context,
      builder: (dialogContext) => _LockUserModal(
        user: user,
        onLock: (days) async {
          Navigator.pop(dialogContext);
          final adminProvider =
              Provider.of<AdminProvider>(context, listen: false);
          final success = await adminProvider.lockUser(user.id, days);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                    success ? 'Khóa tài khoản thành công' : 'Có lỗi xảy ra'),
                backgroundColor: success ? Colors.green : Colors.red,
              ),
            );
          }
        },
        onCancel: () => Navigator.pop(dialogContext),
      ),
    );
  }

  Future<void> _handleUnlockUser(AdminUser user) async {
    final adminProvider = Provider.of<AdminProvider>(context, listen: false);
    final success = await adminProvider.unlockUser(user.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text(success ? 'Mở khóa tài khoản thành công' : 'Có lỗi xảy ra'),
          backgroundColor: success ? Colors.green : Colors.red,
        ),
      );
    }
  }

  void _showDeleteConfirmation(AdminUser user) {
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
            Text('Bạn có chắc muốn xóa người dùng "${user.username}"?'),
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
              final success = await adminProvider.deleteUser(user.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content:
                        Text(success ? 'Đã xóa người dùng' : 'Không thể xóa'),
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
      title: 'Quản Lý Người Dùng',
      child: Consumer<AdminProvider>(
        builder: (context, adminProvider, child) {
          return RefreshIndicator(
            onRefresh: _refreshUsers,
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
                  _buildUsersList(adminProvider),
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
              icon: Icons.people,
              title: 'Tổng users',
              value: adminProvider.totalUsers.toString(),
              color: const Color(0xFF3B82F6),
            ),
            _StatCard(
              icon: Icons.check_circle,
              title: 'Hoạt động',
              value: adminProvider.activeUsers.toString(),
              color: Colors.green,
            ),
            _StatCard(
              icon: Icons.lock,
              title: 'Bị khóa',
              value: adminProvider.lockedUsers.toString(),
              color: Colors.red,
            ),
            _StatCard(
              icon: Icons.workspace_premium,
              title: 'VIP',
              value: adminProvider.vipUsers.toString(),
              color: Colors.purple,
            ),
            _StatCard(
              icon: Icons.admin_panel_settings,
              title: 'Admin',
              value: adminProvider.adminUsers.toString(),
              color: Colors.orange,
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
            width: 300,
            child: TextField(
              controller: _searchController,
              onChanged: (value) => adminProvider.setUserSearchQuery(value),
              decoration: InputDecoration(
                hintText: 'Tìm theo username, email...',
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
          ),
          _buildRoleDropdown(adminProvider),
          _buildStatusDropdown(adminProvider),
          Container(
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
          ),
          IconButton(
            onPressed: _isRefreshing ? null : _refreshUsers,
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

  Widget _buildRoleDropdown(AdminProvider adminProvider) {
    return SizedBox(
      width: 160,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'Vai trò',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: adminProvider.userRoleFilter,
            isExpanded: true,
            isDense: true,
            items: const [
              DropdownMenuItem(value: 'all', child: Text('Tất cả')),
              DropdownMenuItem(value: 'user', child: Text('User')),
              DropdownMenuItem(value: 'admin', child: Text('Admin')),
            ],
            onChanged: (value) {
              if (value != null) {
                adminProvider.setUserRoleFilter(value);
              }
            },
          ),
        ),
      ),
    );
  }

  Widget _buildStatusDropdown(AdminProvider adminProvider) {
    return SizedBox(
      width: 160,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'Trạng thái',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: adminProvider.userStatusFilter,
            isExpanded: true,
            isDense: true,
            items: const [
              DropdownMenuItem(value: 'all', child: Text('Tất cả')),
              DropdownMenuItem(value: 'active', child: Text('Hoạt động')),
              DropdownMenuItem(value: 'locked', child: Text('Bị khóa')),
              DropdownMenuItem(value: 'vip', child: Text('VIP')),
            ],
            onChanged: (value) {
              if (value != null) {
                adminProvider.setUserStatusFilter(value);
              }
            },
          ),
        ),
      ),
    );
  }

  Widget _buildUsersList(AdminProvider adminProvider) {
    if (adminProvider.isLoadingUsers) {
      return _buildLoadingState();
    }

    final users = adminProvider.filteredUsers;

    if (users.isEmpty) {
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
                  '${users.length} người dùng',
                  style: TextStyle(
                      fontWeight: FontWeight.w600, color: Colors.grey[700]),
                ),
              ],
            ),
          ),
          _viewMode == 'grid' ? _buildGridView(users) : _buildListView(users),
        ],
      ),
    );
  }

  Widget _buildGridView(List<AdminUser> users) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 1200
            ? 4
            : constraints.maxWidth > 900
                ? 3
                : constraints.maxWidth > 600
                    ? 2
                    : 1;

        return Padding(
          padding: const EdgeInsets.all(16),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 1.2,
            ),
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              return _UserCard(
                user: user,
                onEdit: () => _showEditUserModal(user),
                onLock: () => _showLockUserModal(user),
                onUnlock: () => _handleUnlockUser(user),
                onDelete: () => _showDeleteConfirmation(user),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildListView(List<AdminUser> users) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: users.length,
      separatorBuilder: (_, __) => Divider(height: 1, color: Colors.grey[200]),
      itemBuilder: (context, index) {
        final user = users[index];
        return _UserListTile(
          user: user,
          onEdit: () => _showEditUserModal(user),
          onLock: () => _showLockUserModal(user),
          onUnlock: () => _handleUnlockUser(user),
          onDelete: () => _showDeleteConfirmation(user),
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
            Icon(Icons.people_outline, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Không tìm thấy người dùng',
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
          color: isSelected ? const Color(0xFF3B82F6) : Colors.transparent,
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

class _UserCard extends StatelessWidget {
  final AdminUser user;
  final VoidCallback onEdit;
  final VoidCallback onLock;
  final VoidCallback onUnlock;
  final VoidCallback onDelete;

  const _UserCard({
    required this.user,
    required this.onEdit,
    required this.onLock,
    required this.onUnlock,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: user.role == 'admin'
                    ? Colors.orange[100]
                    : Colors.blue[100],
                child: Icon(
                  user.role == 'admin'
                      ? Icons.admin_panel_settings
                      : Icons.person,
                  color: user.role == 'admin' ? Colors.orange : Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            user.username,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (user.isVip) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.workspace_premium,
                              color: Colors.purple, size: 16),
                        ],
                      ],
                    ),
                    Text(
                      user.roleLabel,
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.email, size: 14, color: Colors.grey),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  user.email,
                  style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.attach_money, size: 14, color: Colors.grey),
              const SizedBox(width: 6),
              Text(
                'Đã chi: ${user.formattedTotalSpent}',
                style: TextStyle(fontSize: 12, color: Colors.grey[700]),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: user.isLocked ? Colors.red[50] : Colors.green[50],
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  user.isLocked ? Icons.lock : Icons.check_circle,
                  size: 12,
                  color: user.isLocked ? Colors.red : Colors.green,
                ),
                const SizedBox(width: 4),
                Text(
                  user.statusLabel,
                  style: TextStyle(
                    fontSize: 11,
                    color: user.isLocked ? Colors.red : Colors.green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (user.isLocked && user.lockedUntil != null) ...[
            const SizedBox(height: 4),
            Text(
              'Khóa đến: ${formatDate(user.lockedUntil!)}',
              style: const TextStyle(fontSize: 11, color: Colors.red),
            ),
          ],
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: onEdit,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.edit, size: 14, color: Colors.blue),
                        SizedBox(width: 4),
                        Text('Sửa',
                            style: TextStyle(
                                fontSize: 12,
                                color: Colors.blue,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: user.isLocked ? onUnlock : onLock,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: user.isLocked ? Colors.green[50] : Colors.orange[50],
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    user.isLocked ? Icons.lock_open : Icons.lock,
                    size: 16,
                    color: user.isLocked ? Colors.green : Colors.orange,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: onDelete,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red[50],
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(Icons.delete, size: 16, color: Colors.red),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UserListTile extends StatelessWidget {
  final AdminUser user;
  final VoidCallback onEdit;
  final VoidCallback onLock;
  final VoidCallback onUnlock;
  final VoidCallback onDelete;

  const _UserListTile({
    required this.user,
    required this.onEdit,
    required this.onLock,
    required this.onUnlock,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: CircleAvatar(
        backgroundColor:
            user.role == 'admin' ? Colors.orange[100] : Colors.blue[100],
        child: Icon(
          user.role == 'admin' ? Icons.admin_panel_settings : Icons.person,
          color: user.role == 'admin' ? Colors.orange : Colors.blue,
        ),
      ),
      title: Row(
        children: [
          Text(user.username,
              style: const TextStyle(fontWeight: FontWeight.w600)),
          if (user.isVip) ...[
            const SizedBox(width: 6),
            const Icon(Icons.workspace_premium, color: Colors.purple, size: 18),
          ],
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: user.isLocked ? Colors.red[50] : Colors.green[50],
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              user.statusLabel,
              style: TextStyle(
                fontSize: 11,
                color: user.isLocked ? Colors.red : Colors.green,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(user.email, style: TextStyle(color: Colors.grey[600])),
          Text('Đã chi: ${user.formattedTotalSpent}',
              style: TextStyle(fontSize: 12, color: Colors.grey[500])),
        ],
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
            icon: Icon(
              user.isLocked ? Icons.lock_open : Icons.lock,
              color: user.isLocked ? Colors.green : Colors.orange,
            ),
            onPressed: user.isLocked ? onUnlock : onLock,
            tooltip: user.isLocked ? 'Mở khóa' : 'Khóa',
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

// ==================== MODALS ====================

class _EditUserModal extends StatefulWidget {
  final AdminUser user;
  final Function(String, String, String) onSave;
  final VoidCallback onCancel;

  const _EditUserModal({
    required this.user,
    required this.onSave,
    required this.onCancel,
  });

  @override
  State<_EditUserModal> createState() => _EditUserModalState();
}

class _EditUserModalState extends State<_EditUserModal> {
  late TextEditingController _usernameController;
  late TextEditingController _emailController;
  late String _selectedRole;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController(text: widget.user.username);
    _emailController = TextEditingController(text: widget.user.email);
    _selectedRole = widget.user.role;
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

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
            Row(
              children: [
                const Icon(Icons.edit, color: Color(0xFF3B82F6)),
                const SizedBox(width: 12),
                const Text(
                  'Chỉnh Sửa Người Dùng',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                IconButton(
                    icon: const Icon(Icons.close), onPressed: widget.onCancel),
              ],
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _usernameController,
              decoration: InputDecoration(
                labelText: 'Username *',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _emailController,
              decoration: InputDecoration(
                labelText: 'Email *',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 16),
            InputDecorator(
              decoration: InputDecoration(
                labelText: 'Vai trò',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedRole,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(value: 'user', child: Text('User')),
                    DropdownMenuItem(value: 'admin', child: Text('Admin')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedRole = value);
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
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
                    onPressed: () {
                      if (_usernameController.text.isEmpty ||
                          _emailController.text.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Vui lòng điền đầy đủ thông tin'),
                              backgroundColor: Colors.orange),
                        );
                        return;
                      }
                      widget.onSave(_usernameController.text,
                          _emailController.text, _selectedRole);
                    },
                    icon: const Icon(Icons.save, color: Colors.white),
                    label: const Text('Cập nhật',
                        style: TextStyle(color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3B82F6),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LockUserModal extends StatefulWidget {
  final AdminUser user;
  final Function(int) onLock;
  final VoidCallback onCancel;

  const _LockUserModal({
    required this.user,
    required this.onLock,
    required this.onCancel,
  });

  @override
  State<_LockUserModal> createState() => _LockUserModalState();
}

class _LockUserModalState extends State<_LockUserModal> {
  final TextEditingController _daysController = TextEditingController();

  @override
  void dispose() {
    _daysController.dispose();
    super.dispose();
  }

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
            Row(
              children: [
                const Icon(Icons.lock, color: Colors.orange),
                const SizedBox(width: 12),
                const Text(
                  'Khóa Tài Khoản',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                IconButton(
                    icon: const Icon(Icons.close), onPressed: widget.onCancel),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Bạn đang khóa tài khoản của "${widget.user.username}"',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _daysController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Số ngày khóa *',
                hintText: 'Nhập số ngày...',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 24),
            Row(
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
                    onPressed: () {
                      final days = int.tryParse(_daysController.text);
                      if (days == null || days <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Vui lòng nhập số ngày hợp lệ'),
                              backgroundColor: Colors.orange),
                        );
                        return;
                      }
                      widget.onLock(days);
                    },
                    icon: const Icon(Icons.lock, color: Colors.white),
                    label: const Text('Khóa',
                        style: TextStyle(color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
