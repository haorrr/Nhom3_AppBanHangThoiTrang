import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../../providers/admin_provider.dart';
import '../../models/admin_models.dart';
import '../../widgets/admin_layout.dart';
import '../../utils/constants.dart';

/// ManagePostsScreen - Quản lý bài viết
class ManagePostsScreen extends StatefulWidget {
  const ManagePostsScreen({super.key});

  @override
  State<ManagePostsScreen> createState() => _ManagePostsScreenState();
}

class _ManagePostsScreenState extends State<ManagePostsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _viewMode = 'grid';
  String _sortBy = 'newest';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadPosts();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPosts() async {
    final adminProvider = Provider.of<AdminProvider>(context, listen: false);
    await adminProvider.fetchPosts();
  }

  Future<void> _refreshPosts() async {
    await _loadPosts();
  }

  List<AdminPost> _getSortedPosts(List<AdminPost> posts) {
    final sorted = List<AdminPost>.from(posts);
    switch (_sortBy) {
      case 'newest':
        sorted.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case 'oldest':
        sorted.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        break;
      case 'most_comments':
        sorted.sort((a, b) => b.comments.length.compareTo(a.comments.length));
        break;
    }
    return sorted;
  }

  void _showPostFormModal({AdminPost? post}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => _PostFormModal(
        post: post,
        onSave: (data) async {
          Navigator.pop(dialogContext);
          final adminProvider =
              Provider.of<AdminProvider>(context, listen: false);
          final success = post != null
              ? await adminProvider.updatePost(post.id, data)
              : await adminProvider.createPost(data);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(success
                    ? (post != null
                        ? 'Cập nhật bài viết thành công'
                        : 'Tạo bài viết thành công')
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

  void _showPostDetailModal(AdminPost post) {
    showDialog(
      context: context,
      builder: (dialogContext) => _PostDetailModal(
        post: post,
        onEdit: () {
          Navigator.pop(dialogContext);
          _showPostFormModal(post: post);
        },
        onDelete: () {
          Navigator.pop(dialogContext);
          _showDeleteConfirmation(post);
        },
        onClose: () => Navigator.pop(dialogContext),
      ),
    );
  }

  void _showDeleteConfirmation(AdminPost post) {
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
            Text('Bạn có chắc muốn xóa bài viết "${post.title}"?'),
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
              final success = await adminProvider.deletePost(post.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content:
                        Text(success ? 'Đã xóa bài viết' : 'Không thể xóa'),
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
      title: 'Quản Lý Bài Viết',
      actions: [
        ElevatedButton.icon(
          onPressed: () => _showPostFormModal(),
          icon: const Icon(Icons.add, color: Colors.white, size: 20),
          label:
              const Text('Tạo Bài Viết', style: TextStyle(color: Colors.white)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF10B981),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      ],
      child: Consumer<AdminProvider>(
        builder: (context, adminProvider, child) {
          return RefreshIndicator(
            onRefresh: _refreshPosts,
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
                  _buildPostsList(adminProvider),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

 Widget _buildStatsCards(AdminProvider adminProvider) {
  final totalComments = adminProvider.posts.fold<int>(0, (sum, p) => sum + p.comments.length);

  return LayoutBuilder(
    builder: (context, constraints) {
      // Nếu chiều rộng màn hình nhỏ hơn 600px, xếp chồng lên nhau
      if (constraints.maxWidth < 600) {
        return Column(
          children: [
            _StatCard(
              icon: Icons.article,
              title: 'Tổng bài viết',
              value: adminProvider.totalPosts.toString(),
              color: const Color(0xFF3B82F6),
            ),
            const SizedBox(height: 12),
            _StatCard(
              icon: Icons.comment,
              title: 'Tổng bình luận',
              value: totalComments.toString(),
              color: const Color(0xFF10B981),
            ),
          ],
        );
      }

      // Ngược lại thì hiển thị hàng ngang như cũ
      return Row(
        children: [
          Expanded(
            child: _StatCard(
              icon: Icons.article,
              title: 'Tổng bài viết',
              value: adminProvider.totalPosts.toString(),
              color: const Color(0xFF3B82F6),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _StatCard(
              icon: Icons.comment,
              title: 'Tổng bình luận',
              value: totalComments.toString(),
              color: const Color(0xFF10B981),
            ),
          ),
        ],
      );
    },
  );
}

  Widget _buildFilters(AdminProvider adminProvider) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      alignment: WrapAlignment.spaceBetween,
      children: [
        SizedBox(
          width: 250,
          child: TextField(
            controller: _searchController,
            onChanged: adminProvider.setPostSearchQuery,
            decoration: InputDecoration(
              hintText: 'Tìm kiếm bài viết...',
              prefixIcon: const Icon(Icons.search, size: 20),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey[300]!),
                borderRadius: BorderRadius.circular(10),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _sortBy,
                  items: const [
                    DropdownMenuItem(value: 'newest', child: Text('Mới nhất')),
                    DropdownMenuItem(value: 'oldest', child: Text('Cũ nhất')),
                    DropdownMenuItem(
                        value: 'most_comments', child: Text('Nhiều bình luận')),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _sortBy = value);
                  },
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey[300]!),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.grid_view,
                        color: _viewMode == 'grid'
                            ? const Color(0xFF3B82F6)
                            : Colors.grey),
                    onPressed: () => setState(() => _viewMode = 'grid'),
                  ),
                  IconButton(
                    icon: Icon(Icons.list,
                        color: _viewMode == 'list'
                            ? const Color(0xFF3B82F6)
                            : Colors.grey),
                    onPressed: () => setState(() => _viewMode = 'list'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPostsList(AdminProvider adminProvider) {
    if (adminProvider.isLoadingPosts) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(50),
          child: CircularProgressIndicator(),
        ),
      );
    }

    final posts = _getSortedPosts(adminProvider.filteredPosts);

    if (posts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(50),
          child: Column(
            children: [
              Icon(Icons.article_outlined, size: 64, color: Colors.grey[400]),
              const SizedBox(height: 16),
              Text('Chưa có bài viết nào',
                  style: TextStyle(color: Colors.grey[600], fontSize: 16)),
            ],
          ),
        ),
      );
    }

    if (_viewMode == 'grid') {
      return LayoutBuilder(
        builder: (context, constraints) {
          final crossAxisCount = constraints.maxWidth > 1200
              ? 3
              : constraints.maxWidth > 800
                  ? 2
                  : 1;

          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: constraints.maxWidth < 600 ? 0.8 : 1.0,
            ),
            itemCount: posts.length,
            itemBuilder: (context, index) {
              return _PostGridCard(
                post: posts[index],
                onTap: () => _showPostDetailModal(posts[index]),
                onEdit: () => _showPostFormModal(post: posts[index]),
                onDelete: () => _showDeleteConfirmation(posts[index]),
              );
            },
          );
        },
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: posts.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        return _PostListTile(
          post: posts[index],
          onTap: () => _showPostDetailModal(posts[index]),
          onEdit: () => _showPostFormModal(post: posts[index]),
          onDelete: () => _showDeleteConfirmation(posts[index]),
        );
      },
    );
  }
}

// ==================== STAT CARD ====================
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
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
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
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value,
                  style: TextStyle(
                      fontSize: 24, fontWeight: FontWeight.bold, color: color)),
              Text(title,
                  style: TextStyle(fontSize: 14, color: Colors.grey[600])),
            ],
          ),
        ],
      ),
    );
  }
}

// ==================== POST GRID CARD ====================
class _PostGridCard extends StatelessWidget {
  final AdminPost post;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _PostGridCard({
    required this.post,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(12)),
                child: post.image != null
                    ? Image.network(
                        ApiConstants.getImageUrl(post.image!),
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _buildImagePlaceholder(),
                      )
                    : _buildImagePlaceholder(),
              ),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(post.title,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    Text(post.shortContent,
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    const Spacer(),
                    Row(
                      children: [
                        Text(formatDate(post.createdAt),
                            style: TextStyle(
                                fontSize: 11, color: Colors.grey[500])),
                        const Spacer(),
                        InkWell(
                          onTap: onEdit,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.blue[50],
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(Icons.edit,
                                size: 14, color: Colors.blue),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: onDelete,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.red[50],
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(Icons.delete,
                                size: 14, color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePlaceholder() {
    return Container(
      color: Colors.grey[200],
      child:
          Center(child: Icon(Icons.image, size: 40, color: Colors.grey[400])),
    );
  }
}

// ==================== POST LIST TILE ====================
class _PostListTile extends StatelessWidget {
  final AdminPost post;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _PostListTile({
    required this.post,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      onTap: onTap,
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 80,
          height: 60,
          child: post.image != null
              ? Image.network(
                  ApiConstants.getImageUrl(post.image!),
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: Colors.grey[200],
                    child: Icon(Icons.image, color: Colors.grey[400]),
                  ),
                )
              : Container(
                  color: Colors.grey[200],
                  child: Icon(Icons.image, color: Colors.grey[400]),
                ),
        ),
      ),
      title: Text(
        post.title,
        style: const TextStyle(fontWeight: FontWeight.w600),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            post.shortContent,
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(post.author,
                  style: TextStyle(fontSize: 11, color: Colors.grey[500])),
              const SizedBox(width: 12),
              Text(formatDate(post.createdAt),
                  style: TextStyle(fontSize: 11, color: Colors.grey[500])),
              const SizedBox(width: 12),
              const Icon(Icons.comment, size: 12, color: Colors.grey),
              const SizedBox(width: 4),
              Text('${post.comments.length}',
                  style: TextStyle(fontSize: 11, color: Colors.grey[500])),
            ],
          ),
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
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: onDelete,
            tooltip: 'Xóa',
          ),
        ],
      ),
    );
  }
}

// ==================== PENDING IMAGE MODEL ====================
class _PendingImage {
  final String name;
  final Uint8List? bytes;
  final String? path;

  _PendingImage({required this.name, this.bytes, this.path});
}

// ==================== POST FORM MODAL - HỖ TRỢ WEB ====================
class _PostFormModal extends StatefulWidget {
  final AdminPost? post;
  final Function(Map<String, dynamic>) onSave;
  final VoidCallback onCancel;

  const _PostFormModal({
    this.post,
    required this.onSave,
    required this.onCancel,
  });

  @override
  State<_PostFormModal> createState() => _PostFormModalState();
}

class _PostFormModalState extends State<_PostFormModal> {
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  String? _imageUrl;
  _PendingImage? _pendingImage;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.post?.title ?? '');
    _contentController =
        TextEditingController(text: widget.post?.content ?? '');
    _imageUrl = widget.post?.image;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  /// Chọn ảnh từ thiết bị - hỗ trợ cả web và mobile
  Future<void> _pickImage() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: true, // QUAN TRỌNG cho web
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;

        // FIX: Chỉ gán path khi không phải là Web để tránh truy cập null
        final pendingImage = _PendingImage(
          name: file.name,
          bytes: file.bytes,
          path: kIsWeb ? null : file.path,
        );

        setState(() => _pendingImage = pendingImage);
        await _uploadImage(pendingImage);
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
      _showSnackBar('Lỗi khi chọn ảnh: $e', Colors.red);
    }
  }

  /// Upload ảnh lên server - hỗ trợ cả web và mobile
  Future<void> _uploadImage(_PendingImage pendingImage) async {
    setState(() => _isUploading = true);

    try {
      final adminProvider = Provider.of<AdminProvider>(context, listen: false);
      String? uploadedUrl;

      // Logic upload đã được fix trước đó, đảm bảo sử dụng bytes trên web
      if (kIsWeb) {
        // Web: Chỉ sử dụng bytes
        if (pendingImage.bytes != null) {
          uploadedUrl = await adminProvider.uploadImageBytes(
            pendingImage.bytes!,
            pendingImage.name,
          );
        }
      } else {
        // Mobile: Ưu tiên path, fallback bytes
        if (pendingImage.path != null) {
          uploadedUrl = await adminProvider.uploadImage(pendingImage.path!);
        } else if (pendingImage.bytes != null) {
          uploadedUrl = await adminProvider.uploadImageBytes(
            pendingImage.bytes!,
            pendingImage.name,
          );
        }
      }

      if (uploadedUrl != null && mounted) {
        setState(() {
          _imageUrl = uploadedUrl;
          _pendingImage = null;
        });
        _showSnackBar('Đã upload ảnh thành công', Colors.green);
      } else {
        setState(() => _pendingImage = null);
        _showSnackBar('Upload ảnh thất bại', Colors.red);
      }
    } catch (e) {
      debugPrint('Error uploading image: $e');
      setState(() => _pendingImage = null);
      _showSnackBar('Lỗi upload: $e', Colors.red);
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  void _removeImage() {
    setState(() {
      _imageUrl = null;
      _pendingImage = null;
    });
  }

  void _showImageSourceBottomSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Chọn nguồn ảnh',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _ImageSourceOption(
                    icon: Icons.photo_library,
                    label: kIsWeb ? 'Chọn file' : 'Chọn ảnh',
                    color: const Color(0xFF3B82F6),
                    onTap: () {
                      Navigator.pop(context);
                      _pickImage();
                    },
                  ),
                  _ImageSourceOption(
                    icon: Icons.link,
                    label: 'Nhập URL',
                    color: const Color(0xFFF59E0B),
                    onTap: () {
                      Navigator.pop(context);
                      _showAddUrlDialog();
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddUrlDialog() {
    final controller = TextEditingController(text: _imageUrl ?? '');
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nhập URL hình ảnh'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'https://example.com/image.jpg',
            prefixIcon: Icon(Icons.link),
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _imageUrl = controller.text.isNotEmpty ? controller.text : null;
              });
              Navigator.pop(context);
            },
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  void _handleSave() {
    if (_titleController.text.isEmpty) {
      _showSnackBar('Vui lòng nhập tiêu đề', Colors.orange);
      return;
    }

    if (_contentController.text.isEmpty) {
      _showSnackBar('Vui lòng nhập nội dung', Colors.orange);
      return;
    }

    widget.onSave({
      'title': _titleController.text,
      'content': _contentController.text,
      'image': _imageUrl,
    });
  }

  Widget _buildImagePreview(_PendingImage pendingImage) {
    if (pendingImage.bytes != null) {
      return Image.memory(
        pendingImage.bytes!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.image, size: 50),
      );
    } else if (pendingImage.path != null && !kIsWeb) {
      return Image.file(
        File(pendingImage.path!),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.image, size: 50),
      );
    }
    return const Icon(Icons.image, size: 50);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.post != null;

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
                  Icon(
                    isEditing ? Icons.edit : Icons.add_circle,
                    color: const Color(0xFF3B82F6),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    isEditing ? 'Chỉnh Sửa Bài Viết' : 'Tạo Bài Viết Mới',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: widget.onCancel,
                  ),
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
                    TextField(
                      controller: _titleController,
                      decoration: InputDecoration(
                        labelText: 'Tiêu đề *',
                        hintText: 'Nhập tiêu đề bài viết...',
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _contentController,
                      maxLines: 8,
                      decoration: InputDecoration(
                        labelText: 'Nội dung *',
                        hintText: 'Nhập nội dung bài viết...',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Image section
                    Row(
                      children: [
                        const Text(
                          'Hình ảnh',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const Spacer(),
                        if (_isUploading)
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Image preview/upload
                    if (_imageUrl != null && _imageUrl!.isNotEmpty)
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              ApiConstants.getImageUrl(_imageUrl!),
                              height: 200,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                height: 200,
                                color: Colors.grey[200],
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.error,
                                          color: Colors.grey[400], size: 40),
                                      const SizedBox(height: 8),
                                      Text('Không tải được ảnh',
                                          style: TextStyle(
                                              color: Colors.grey[600])),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Row(
                              children: [
                                InkWell(
                                  onTap: _showImageSourceBottomSheet,
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.blue,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Icon(Icons.edit,
                                        color: Colors.white, size: 18),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: _removeImage,
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.red,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Icon(Icons.close,
                                        color: Colors.white, size: 18),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    else if (_pendingImage != null)
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(
                              height: 200,
                              width: double.infinity,
                              child: _buildImagePreview(_pendingImage!),
                            ),
                          ),
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.black38,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CircularProgressIndicator(
                                        color: Colors.white),
                                    SizedBox(height: 12),
                                    Text('Đang upload...',
                                        style: TextStyle(color: Colors.white)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      InkWell(
                        onTap: _showImageSourceBottomSheet,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 150,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey[300]!),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_photo_alternate_outlined,
                                  size: 48, color: Colors.grey[400]),
                              const SizedBox(height: 8),
                              Text('Nhấn để thêm hình ảnh',
                                  style: TextStyle(
                                      color: Colors.grey[600], fontSize: 14)),
                              const SizedBox(height: 4),
                              Text('Hỗ trợ: JPG, PNG, GIF, WebP',
                                  style: TextStyle(
                                      color: Colors.grey[400], fontSize: 12)),
                            ],
                          ),
                        ),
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
                      onPressed: _isUploading ? null : _handleSave,
                      icon: Icon(isEditing ? Icons.save : Icons.send,
                          color: Colors.white),
                      label: Text(
                        isEditing ? 'Cập nhật' : 'Đăng bài',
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

// ==================== IMAGE SOURCE OPTION ====================
class _ImageSourceOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ImageSourceOption({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 32),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== POST DETAIL MODAL ====================
class _PostDetailModal extends StatefulWidget {
  final AdminPost post;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onClose;

  const _PostDetailModal({
    required this.post,
    required this.onEdit,
    required this.onDelete,
    required this.onClose,
  });

  @override
  State<_PostDetailModal> createState() => _PostDetailModalState();
}

class _PostDetailModalState extends State<_PostDetailModal> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadComments();
    });
  }

  Future<void> _loadComments() async {
    final adminProvider = Provider.of<AdminProvider>(context, listen: false);
    await adminProvider.fetchComments(widget.post.id);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: 700,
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
                  Expanded(
                    child: Text(
                      widget.post.title,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit, color: Colors.blue),
                    onPressed: widget.onEdit,
                    tooltip: 'Sửa',
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: widget.onDelete,
                    tooltip: 'Xóa',
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: widget.onClose,
                  ),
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
                    // Post info
                    Row(
                      children: [
                        const Icon(Icons.person, size: 16, color: Colors.grey),
                        const SizedBox(width: 6),
                        Text(widget.post.author,
                            style: TextStyle(color: Colors.grey[700])),
                        const SizedBox(width: 16),
                        const Icon(Icons.access_time,
                            size: 16, color: Colors.grey),
                        const SizedBox(width: 6),
                        Text(formatDateTime(widget.post.createdAt),
                            style: TextStyle(color: Colors.grey[700])),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Image
                    if (widget.post.image != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          ApiConstants.getImageUrl(widget.post.image!),
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            height: 200,
                            color: Colors.grey[200],
                            child: Center(
                                child: Icon(Icons.broken_image,
                                    color: Colors.grey[400], size: 40)),
                          ),
                        ),
                      ),
                    if (widget.post.image != null) const SizedBox(height: 16),

                    // Content
                    Text(widget.post.content,
                        style: const TextStyle(fontSize: 15, height: 1.6)),
                    const SizedBox(height: 24),

                    // Comments section
                    const Divider(),
                    const SizedBox(height: 16),
                    _buildCommentsSection(),
                  ],
                ),
              ),
            ),

            // Close button
            Container(
              padding: const EdgeInsets.all(16),
              child: ElevatedButton(
                onPressed: widget.onClose,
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

  Widget _buildCommentsSection() {
    return Consumer<AdminProvider>(
      builder: (context, adminProvider, child) {
        final comments = adminProvider.comments;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.comment, color: Color(0xFF3B82F6)),
                const SizedBox(width: 8),
                Text(
                  'Bình luận (${comments.length})',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                if (adminProvider.isLoadingComments)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (comments.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.chat_bubble_outline,
                          size: 40, color: Colors.grey[400]),
                      const SizedBox(height: 8),
                      Text('Chưa có bình luận',
                          style: TextStyle(color: Colors.grey[600])),
                    ],
                  ),
                ),
              )
            else
              ...comments.map((comment) => _CommentItem(
                    comment: comment,
                    postId: widget.post.id,
                  )),
          ],
        );
      },
    );
  }
}

// ==================== COMMENT ITEM ====================
class _CommentItem extends StatelessWidget {
  final PostComment comment;
  final int postId;

  const _CommentItem({
    required this.comment,
    required this.postId,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: const Color(0xFF3B82F6).withValues(alpha: 0.1),
                child: Text(
                  comment.author.isNotEmpty
                      ? comment.author[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                      color: Color(0xFF3B82F6), fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(comment.author,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text(
                      formatDateTime(comment.createdAt),
                      style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete, size: 18, color: Colors.red),
                onPressed: () async {
                  final adminProvider =
                      Provider.of<AdminProvider>(context, listen: false);
                  await adminProvider.deleteComment(postId, comment.id);
                },
                tooltip: 'Xóa',
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(comment.content),

          // Replies
          if (comment.replies.isNotEmpty) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.only(left: 24),
              child: Column(
                children: comment.replies
                    .map((reply) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: Colors.grey.withValues(alpha: 0.2)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 12,
                                    backgroundColor:
                                        Colors.green.withValues(alpha: 0.1),
                                    child: Text(
                                      reply.author.isNotEmpty
                                          ? reply.author[0].toUpperCase()
                                          : '?',
                                      style: const TextStyle(
                                          fontSize: 10, color: Colors.green),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(reply.author,
                                      style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600)),
                                  const SizedBox(width: 8),
                                  Text(formatDateShort(reply.createdAt),
                                      style: TextStyle(
                                          fontSize: 10,
                                          color: Colors.grey[500])),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(reply.content,
                                  style: const TextStyle(fontSize: 13)),
                            ],
                          ),
                        ))
                    .toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
