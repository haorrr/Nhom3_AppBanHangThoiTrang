import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:file_picker/file_picker.dart'; // THÊM IMPORT NÀY
import '../utils/constants.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  final http.Client _client = http.Client();
  String? _authToken;

  // Set authentication token
  void setAuthToken(String token) {
    _authToken = token;
  }

  // Clear authentication token
  void clearAuthToken() {
    _authToken = null;
  }

  // Get headers with auth token
  Map<String, String> get _headers {
    final headers = <String, String>{
      'Content-Type': 'application/json; charset=utf-8',
      'Accept': 'application/json',
      'Accept-Charset': 'utf-8',
    };
    if (_authToken != null) {
      headers['Authorization'] = 'Bearer $_authToken';
    }
    return headers;
  }

  // GET request
  Future<Map<String, dynamic>> get(String endpoint) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}$endpoint');
      if (kDebugMode) {
        debugPrint('[API GET] ${url.toString()}');
      }

      final response = await _client
          .get(url, headers: _headers)
          .timeout(const Duration(seconds: 30));

      if (kDebugMode) {
        debugPrint('[API GET Response] Status: ${response.statusCode}');
      }
      return _handleResponse(response);
    } on SocketException {
      throw ApiException('Không có kết nối internet');
    } on TimeoutException {
      throw ApiException('Kết nối quá chậm, vui lòng thử lại');
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[API GET Error] $e');
      }
      throw ApiException('Lỗi kết nối: $e');
    }
  }

  // GET request that returns raw dynamic (can be List or Map)
  Future<dynamic> getRaw(String endpoint) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}$endpoint');
      if (kDebugMode) {
        debugPrint('[API GET RAW] ${url.toString()}');
      }

      final response = await _client
          .get(url, headers: _headers)
          .timeout(const Duration(seconds: 30));

      if (kDebugMode) {
        debugPrint('[API GET RAW Response] Status: ${response.statusCode}');
      }
      return _handleResponseRaw(response);
    } on SocketException {
      throw ApiException('Không có kết nối internet');
    } on TimeoutException {
      throw ApiException('Kết nối quá chậm, vui lòng thử lại');
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[API GET RAW Error] $e');
      }
      throw ApiException('Lỗi kết nối: $e');
    }
  }

  // POST request
  Future<Map<String, dynamic>> post(
      String endpoint, Map<String, dynamic> data) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}$endpoint');
      if (kDebugMode) {
        debugPrint('[API POST] ${url.toString()}');
      }

      final response = await _client
          .post(
            url,
            headers: _headers,
            body: utf8.encode(json.encode(data)),
          )
          .timeout(const Duration(seconds: 30));

      if (kDebugMode) {
        debugPrint('[API POST Response] Status: ${response.statusCode}');
      }
      return _handleResponse(response);
    } on SocketException {
      throw ApiException('Không có kết nối internet');
    } on TimeoutException {
      throw ApiException('Kết nối quá chậm, vui lòng thử lại');
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[API POST Error] $e');
      }
      throw ApiException('Lỗi kết nối: $e');
    }
  }

  // PUT request
  Future<Map<String, dynamic>> put(
      String endpoint, Map<String, dynamic> data) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}$endpoint');
      if (kDebugMode) {
        debugPrint('[API PUT] ${url.toString()}');
      }

      final response = await _client
          .put(
            url,
            headers: _headers,
            body: utf8.encode(json.encode(data)),
          )
          .timeout(const Duration(seconds: 30));

      if (kDebugMode) {
        debugPrint('[API PUT Response] Status: ${response.statusCode}');
      }
      return _handleResponse(response);
    } on SocketException {
      throw ApiException('Không có kết nối internet');
    } on TimeoutException {
      throw ApiException('Kết nối quá chậm, vui lòng thử lại');
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[API PUT Error] $e');
      }
      throw ApiException('Lỗi kết nối: $e');
    }
  }

  // DELETE request
  Future<Map<String, dynamic>> delete(String endpoint) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}$endpoint');
      if (kDebugMode) {
        debugPrint('[API DELETE] ${url.toString()}');
      }

      final response = await _client
          .delete(url, headers: _headers)
          .timeout(const Duration(seconds: 30));

      if (kDebugMode) {
        debugPrint('[API DELETE Response] Status: ${response.statusCode}');
      }
      return _handleResponse(response);
    } on SocketException {
      throw ApiException('Không có kết nối internet');
    } on TimeoutException {
      throw ApiException('Kết nối quá chậm, vui lòng thử lại');
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[API DELETE Error] $e');
      }
      throw ApiException('Lỗi kết nối: $e');
    }
  }

  // Handle HTTP response với UTF-8 decoding - hỗ trợ cả List và Map
  Map<String, dynamic> _handleResponse(http.Response response) {
    try {
      // Decode response với UTF-8
      final responseBody = utf8.decode(response.bodyBytes);
      if (kDebugMode) {
        debugPrint('[API Response Body] $responseBody');
      }

      // Parse JSON
      final decodedData = json.decode(responseBody);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        // Handle cả List và Map responses
        if (decodedData is Map<String, dynamic>) {
          return decodedData;
        } else if (decodedData is List) {
          // Wrap List trong một Map để tương thích với kiểu trả về
          return {'data': decodedData};
        } else {
          return {'data': decodedData};
        }
      } else {
        String message = 'Có lỗi xảy ra';
        if (decodedData is Map<String, dynamic>) {
          message = decodedData['message'] ?? message;
        }
        if (kDebugMode) {
          debugPrint(
              '[API Error] Status: ${response.statusCode}, Message: $message');
        }
        throw ApiException(message, response.statusCode);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[API Parse Error] $e');
      }
      if (e is ApiException) rethrow;

      // Handle cases where response might not be JSON
      if (response.statusCode >= 400) {
        throw ApiException(
            'Lỗi server (${response.statusCode})', response.statusCode);
      }

      throw ApiException('Lỗi xử lý phản hồi: $e', response.statusCode);
    }
  }

  // Handle HTTP response trả về dynamic (List hoặc Map)
  dynamic _handleResponseRaw(http.Response response) {
    try {
      // Decode response với UTF-8
      final responseBody = utf8.decode(response.bodyBytes);
      if (kDebugMode) {
        debugPrint('[API Response Body Raw] $responseBody');
      }

      // Parse JSON
      final decodedData = json.decode(responseBody);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        // Return raw data (có thể là List hoặc Map)
        return decodedData;
      } else {
        String message = 'Có lỗi xảy ra';
        if (decodedData is Map<String, dynamic>) {
          message = decodedData['message'] ?? message;
        }
        if (kDebugMode) {
          debugPrint(
              '[API Error] Status: ${response.statusCode}, Message: $message');
        }
        throw ApiException(message, response.statusCode);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[API Parse Error Raw] $e');
      }
      if (e is ApiException) rethrow;

      // Handle cases where response might not be JSON
      if (response.statusCode >= 400) {
        throw ApiException(
            'Lỗi server (${response.statusCode})', response.statusCode);
      }

      throw ApiException('Lỗi xử lý phản hồi: $e', response.statusCode);
    }
  }

  // Upload file từ path (cho mobile)
  Future<Map<String, dynamic>> uploadFile(String endpoint, String filePath,
      {String fieldName = 'image'}) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}$endpoint');
      if (kDebugMode) {
        debugPrint('[API Upload] ${url.toString()}');
      }

      final request = http.MultipartRequest('POST', url);

      // Add auth header if available
      if (_authToken != null) {
        request.headers['Authorization'] = 'Bearer $_authToken';
      }

      // Add file
      final file = await http.MultipartFile.fromPath(fieldName, filePath);
      request.files.add(file);

      final streamedResponse =
          await request.send().timeout(const Duration(seconds: 60));

      final response = await http.Response.fromStream(streamedResponse);
      if (kDebugMode) {
        debugPrint('[API Upload Response] Status: ${response.statusCode}');
      }

      return _handleResponse(response);
    } on SocketException {
      throw ApiException('Không có kết nối internet');
    } on TimeoutException {
      throw ApiException('Upload quá chậm, vui lòng thử lại');
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[API Upload Error] $e');
      }
      throw ApiException('Lỗi upload: $e');
    }
  }

  /// Upload file từ bytes (cho web platform)
  /// Sử dụng khi file_picker trả về bytes thay vì path
  Future<Map<String, dynamic>> uploadFileBytes(
    String endpoint,
    Uint8List bytes,
    String fileName, {
    String fieldName = 'image', // QUAN TRỌNG: Thêm tham số fieldName
  }) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}$endpoint');
      if (kDebugMode) {
        debugPrint('[API Upload Bytes] ${url.toString()}');
        debugPrint('[API Upload Bytes] File: $fileName, Size: ${bytes.length}');
      }

      final request = http.MultipartRequest('POST', url);

      // Add auth header if available
      if (_authToken != null) {
        request.headers['Authorization'] = 'Bearer $_authToken';
      }

      // Xác định content type từ extension (Bổ sung các định dạng 3D)
      String contentType = 'application/octet-stream';
      final ext = fileName.toLowerCase().split('.').last;
      switch (ext) {
        case 'png':
          contentType = 'image/png';
          break;
        case 'gif':
          contentType = 'image/gif';
          break;
        case 'webp':
          contentType = 'image/webp';
          break;
        case 'svg':
          contentType = 'image/svg+xml';
          break;
        case 'bmp':
          contentType = 'image/bmp';
          break;
        case 'ico':
          contentType = 'image/x-icon';
          break;
        // Bổ sung Content Type cho file 3D (dựa trên upload-3d.js)
        case 'glb':
          contentType = 'model/gltf-binary';
          break;
        case 'gltf':
          contentType = 'model/gltf+json';
          break;
        case 'fbx':
          contentType =
              'application/octet-stream'; // Thường là application/octet-stream
          break;
        case 'jpg':
        case 'jpeg':
          contentType = 'image/jpeg';
          break;
        default:
          contentType = 'application/octet-stream';
      }

      // Nếu file là 3D, hãy đặt Content Type phù hợp
      if (fieldName == 'model3d') {
        if (ext == 'glb') {
          contentType = 'model/gltf-binary';
        } else if (ext == 'gltf') {
          contentType = 'model/gltf+json';
        }
      }

      // Add file từ bytes
      request.files.add(
        http.MultipartFile.fromBytes(
          fieldName, // SỬ DỤNG fieldName ĐỂ KHỚP VỚI MULTER
          bytes,
          filename: fileName,
          contentType: MediaType.parse(contentType),
        ),
      );

      final streamedResponse =
          await request.send().timeout(const Duration(seconds: 60));

      final response = await http.Response.fromStream(streamedResponse);
      if (kDebugMode) {
        debugPrint(
            '[API Upload Bytes Response] Status: ${response.statusCode}');
        debugPrint('[API Upload Bytes Response] Body: ${response.body}');
      }

      return _handleResponse(response);
    } on SocketException {
      throw ApiException('Không có kết nối internet');
    } on TimeoutException {
      throw ApiException('Upload quá chậm, vui lòng thử lại');
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[API Upload Bytes Error] $e');
      }
      throw ApiException('Lỗi upload: $e');
    }
  }

  // API Thử đồ Online (Đã cập nhật để nhận FilePickerResult)
  Future<Map<String, dynamic>> tryOn({
    required FilePickerResult personFileResult, // THAY ĐỔI
    required String garmentImageUrl,
  }) async {
    try {
      final endpoint = '/virtual-tryon/try-on';
      final url = Uri.parse('${ApiConstants.baseUrl}$endpoint');
      if (kDebugMode) {
        debugPrint('[API POST TryOn] ${url.toString()}');
      }

      final request = http.MultipartRequest('POST', url);
      final file = personFileResult.files.first; // Lấy file đầu tiên

      // 1. Thêm Auth Header
      if (_authToken != null) {
        request.headers['Authorization'] = 'Bearer $_authToken';
      }

      // 2. Thêm file ảnh người (field name là 'personImage')
      http.MultipartFile personMultipartFile;

      if (kIsWeb) {
        // WEB: Dùng bytes
        personMultipartFile = http.MultipartFile.fromBytes(
          'personImage',
          file.bytes!,
          filename: file.name,
          contentType: MediaType('image', file.extension!),
        );
      } else {
        // MOBILE: Dùng path
        personMultipartFile = await http.MultipartFile.fromPath(
          'personImage',
          file.path!,
          filename: file.name,
        );
      }
      request.files.add(personMultipartFile);

      // 3. Thêm URL sản phẩm vào body (field name là 'garmentImageUrl')
      request.fields['garmentImageUrl'] = garmentImageUrl;

      // Try-on có thể mất nhiều thời gian, đặt timeout 90 giây
      final streamedResponse =
          await request.send().timeout(const Duration(seconds: 90));

      final response = await http.Response.fromStream(streamedResponse);
      if (kDebugMode) {
        debugPrint('[API TryOn Response] Status: ${response.statusCode}');
      }

      return _handleResponse(response);
    } on SocketException {
      throw ApiException('Không có kết nối internet');
    } on TimeoutException {
      throw ApiException(
          'Quá trình xử lý quá chậm (hết thời gian), vui lòng thử lại.');
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[API TryOn Error] $e');
      }
      throw ApiException('Lỗi thử đồ: $e');
    }
  }

  // Dispose resources
  void dispose() {
    _client.close();
  }
}

// API Response wrapper
class ApiResponse<T> {
  final T? data;
  final String? message;
  final bool success;
  final int? statusCode;

  ApiResponse({
    this.data,
    this.message,
    required this.success,
    this.statusCode,
  });

  factory ApiResponse.success(T data, [String? message]) {
    return ApiResponse(
      data: data,
      message: message,
      success: true,
    );
  }

  factory ApiResponse.error(String message, [int? statusCode]) {
    return ApiResponse(
      message: message,
      success: false,
      statusCode: statusCode,
    );
  }

  factory ApiResponse.fromJson(
      Map<String, dynamic> json, T Function(dynamic) fromJson) {
    try {
      return ApiResponse.success(
        fromJson(json['data'] ?? json),
        json['message'],
      );
    } catch (e) {
      return ApiResponse.error('Lỗi parse dữ liệu: $e');
    }
  }
}
