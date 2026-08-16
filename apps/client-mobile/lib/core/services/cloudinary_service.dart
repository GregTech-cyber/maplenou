import 'dart:io';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

class CloudinaryService {
  static const _cloudName = 'dkobaidiv';
  static const _uploadPreset = 'mkn_products';
  static const _folder = 'makplenou/products';
  static const _uploadUrl =
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload';

  final Dio _dio;

  CloudinaryService() : _dio = Dio();

  Future<String> uploadImage(XFile file) async {
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          file.path,
          filename: file.name,
        ),
        'upload_preset': _uploadPreset,
        'folder': _folder,
        // transformation supprimée pour unsigned upload
      });

      final response = await _dio.post(
        _uploadUrl,
        data: formData,
        options: Options(
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
        ),
      );

      final secureUrl = response.data['secure_url'] as String?;
      if (secureUrl == null) {
        throw CloudinaryException('URL manquante dans la réponse Cloudinary');
      }
      return secureUrl;
    } on DioException catch (e) {
      final msg = e.response?.data?['error']?['message'] ?? e.message;
      throw CloudinaryException('Upload échoué : $msg');
    }
  }
}

class CloudinaryException implements Exception {
  final String message;
  const CloudinaryException(this.message);

  @override
  String toString() => 'CloudinaryException: $message';
}