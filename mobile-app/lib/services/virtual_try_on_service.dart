import 'dart:io';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Cần thêm thư viện này

class VirtualTryOnService {
  final Dio _dio = Dio();
  final String baseUrl = "http://10.0.2.2:5000/api/virtual-tryon"; 

  Future<String?> tryOn({required File personImage, required String garmentImageUrl}) async {
    try {
      // 1. Lấy Token từ bộ nhớ máy (Giả sử bạn đã lưu lúc Login)
      final prefs = await SharedPreferences.getInstance();
      final String? token = prefs.getString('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'); // Thay 'user_token' bằng key bạn dùng

      String fileName = personImage.path.split('/').last;
      
      FormData formData = FormData.fromMap({
        "personImage": await MultipartFile.fromFile(
          personImage.path,
          filename: fileName,
        ),
        "garmentImageUrl": garmentImageUrl,
      });

      // 2. Gửi request kèm Header Authorization
      Response response = await _dio.post(
        '$baseUrl/try-on',
        data: formData,
        options: Options(
          headers: {
            // Thêm dòng này nếu Backend yêu cầu xác thực
            if (token != null) "Authorization": "Bearer $token",
            "Content-Type": "multipart/form-data",
          },
          sendTimeout: const Duration(seconds: 60),
          receiveTimeout: const Duration(seconds: 60),
        ),
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        return response.data['resultImage']?.toString() ?? "";
      } else {
        throw Exception(response.data['message'] ?? 'Lỗi không xác định');
      }
    } catch (e) {
      print('Error Virtual Try On: $e');
      rethrow;
    }
  }
}