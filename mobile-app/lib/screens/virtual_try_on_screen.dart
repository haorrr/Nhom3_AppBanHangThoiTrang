import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/product.dart'; // Import model Product của bạn
import '../services/virtual_try_on_service.dart';

class VirtualTryOnScreen extends StatefulWidget {
  final Product product; // Nhận sản phẩm từ màn hình trước

  const VirtualTryOnScreen({Key? key, required this.product}) : super(key: key);

  @override
  State<VirtualTryOnScreen> createState() => _VirtualTryOnScreenState();
}

class _VirtualTryOnScreenState extends State<VirtualTryOnScreen> {
  final VirtualTryOnService _service = VirtualTryOnService();
  final ImagePicker _picker = ImagePicker();

  File? _personImage;
  String? _resultImageUrl;
  bool _isLoading = false;
  String? _error;

  // Hàm chọn ảnh từ thư viện
 Future<void> _pickImage() async {
  // Thêm maxWidth, maxHeight và quality để chuẩn hóa dữ liệu trước khi gửi
  final XFile? image = await _picker.pickImage(
    source: ImageSource.gallery,
    maxWidth: 1024,      // Giới hạn chiều rộng để tránh quá tải server
    imageQuality: 85,    // Giảm dung lượng file nhưng vẫn giữ độ nét
  );
  
  if (image != null) {
    setState(() {
      _personImage = File(image.path);
      _error = null;
      _resultImageUrl = null;
    });
  }
}

  // Hàm xử lý Try-On (Submit)
  Future<void> _handleTryOn() async {
    if (_personImage == null) {
      setState(() => _error = "Vui lòng chọn ảnh của bạn trước!");
      return;
    }

    // Lấy URL ảnh và xử lý null
    String garmentUrl = widget.product.image ?? "";

    // Nếu model dùng list images, bạn có thể mở comment dòng dưới:
    // if (widget.product.images != null && widget.product.images!.isNotEmpty) {
    //    garmentUrl = widget.product.images![0];
    // }

    // Kiểm tra tính hợp lệ của URL
    if (garmentUrl.isEmpty) {
      setState(() => _error = "Sản phẩm này không có ảnh hợp lệ để thử!");
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Gọi Service
      final result = await _service.tryOn(
        personImage: _personImage!,
        garmentImageUrl: garmentUrl,
      );

      setState(() {
        // Logic xử lý URL kết quả trả về
        if (result != null && result.isNotEmpty) {
          if (!result.startsWith('http')) {
            // Nếu trả về đường dẫn tương đối, nối thêm domain (Lưu ý IP 10.0.2.2 cho Emulator)
            _resultImageUrl = "http://10.0.2.2:5000$result";
          } else {
            _resultImageUrl = result;
          }
        } else {
          _error = "Không nhận được ảnh kết quả từ server.";
        }
      });
    } catch (e) {
      setState(() => _error = "Lỗi kết nối: ${e.toString()}");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("PHÒNG THỬ ĐỒ ẢO",
            style: TextStyle(letterSpacing: 1.5)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Phần hiển thị Sản phẩm đang thử
            _buildProductInfo(),
            const SizedBox(height: 20),

            // 2. Khu vực upload ảnh (Grid 2 cột)
            Row(
              children: [
                // Cột trái: Ảnh người dùng (Click để upload)
                Expanded(child: _buildUploadCard()),
                const SizedBox(width: 15),
                // Cột phải: Ảnh sản phẩm (Preview)
                Expanded(child: _buildGarmentPreview()),
              ],
            ),
            const SizedBox(height: 20),

            // 3. Thông báo lỗi nếu có
            if (_error != null)
              Container(
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child:
                    Text(_error!, style: const TextStyle(color: Colors.red)),
              ),

            // 4. Nút bấm Thử đồ
            ElevatedButton(
              onPressed:
                  (_isLoading || _personImage == null) ? null : _handleTryOn,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : const Text("THỬ ĐỒ NGAY",
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
            ),

            // 5. Kết quả
            if (_resultImageUrl != null) ...[
              const SizedBox(height: 30),
              const Divider(thickness: 1),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 15),
                child: Text(
                  "KẾT QUẢ CỦA BẠN",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  _resultImageUrl!,
                  fit: BoxFit.cover,
                  loadingBuilder: (ctx, child, loading) {
                    if (loading == null) return child;
                    return const SizedBox(
                      height: 300,
                      child: Center(child: CircularProgressIndicator()),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 300,
                      color: Colors.grey[200],
                      child: const Center(
                          child: Text("Không tải được ảnh kết quả")),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildProductInfo() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFD4AF37)), // Màu vàng gold
        borderRadius: BorderRadius.circular(4),
        color: const Color(0xFFD4AF37).withOpacity(0.05),
      ),
      child: Row(
        children: [
          const Icon(Icons.checkroom, color: Color(0xFFD4AF37)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              "Đang thử: ${widget.product.name}",
              style: const TextStyle(fontWeight: FontWeight.bold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUploadCard() {
    return GestureDetector(
      onTap: _pickImage,
      child: Container(
        height: 200,
        decoration: BoxDecoration(
          color: Colors.grey[100],
          border: Border.all(color: Colors.grey[400]!),
          borderRadius: BorderRadius.circular(8),
        ),
        child: _personImage != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(_personImage!, fit: BoxFit.cover),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.camera_alt, size: 40, color: Colors.grey),
                  SizedBox(height: 8),
                  Text("Tải ảnh của bạn", style: TextStyle(color: Colors.grey)),
                ],
              ),
      ),
    );
  }

  Widget _buildGarmentPreview() {
    // SỬA LỖI Ở ĐÂY: Kiểm tra null an toàn trước khi hiển thị
    final bool hasImage =
        widget.product.image != null && widget.product.image!.isNotEmpty;

    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey[200]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: hasImage
            ? Image.network(
                widget.product.image!, // Dùng dấu ! vì đã check hasImage = true
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Center(
                    child: Icon(Icons.broken_image, color: Colors.grey),
                  );
                },
              )
            : const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.image_not_supported, color: Colors.grey),
                    SizedBox(height: 4),
                    Text("Không có ảnh",
                        style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ),
      ),
    );
  }
}