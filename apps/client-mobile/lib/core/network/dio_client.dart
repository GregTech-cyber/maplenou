import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

const String _baseUrl = 'http://10.0.2.2:8080'; // émulateur Android
// const String _baseUrl = 'https://9475-196-169-9-235.ngrok-free.app'; // Portable physique
// const String _baseUrl = 'http://localhost:8080'; // iOS simulator
// const String _baseUrl = 'https://api.makplenou.com'; // production

const String _tokenKey = 'jwt_token';

final secureStorageProvider = Provider<FlutterSecureStorage>(
      (_) => const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  ),
);

final dioClientProvider = Provider<DioClient>((ref) {
  final storage = ref.read(secureStorageProvider);
  return DioClient(storage);
});

class DioClient {
  final FlutterSecureStorage _storage;
  late final Dio _dio;

  DioClient(this._storage) {
    _dio = Dio(BaseOptions(
      baseUrl:        _baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers:        {'Content-Type': 'application/json'},
    ));

    _dio.interceptors.addAll([
      _AuthInterceptor(_storage, _dio),
      PrettyDioLogger(
        requestHeader:  false,
        requestBody:    true,
        responseBody:   true,
        responseHeader: false,
        compact:        true,
      ),
    ]);
  }

  Dio get dio => _dio;

  Future<void> saveToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  Future<void> deleteToken() =>
      _storage.delete(key: _tokenKey);

  Future<String?> getToken() =>
      _storage.read(key: _tokenKey);
}

class _AuthInterceptor extends Interceptor {
  final FlutterSecureStorage _storage;
  final Dio _dio;

  _AuthInterceptor(this._storage, this._dio);

  // Endpoints qui n'ont pas besoin de token
  static const _publicPaths = ['/api/auth/login', '/api/auth/register'];

  @override
  Future<void> onRequest(
      RequestOptions options,
      RequestInterceptorHandler handler,
      ) async {
    final isPublic = _publicPaths.any((p) => options.path.startsWith(p));

    if (!isPublic) {
      final token = await _storage.read(key: _tokenKey);
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response?.statusCode == 401) {
      // Token expiré → supprimer et rediriger vers login
      _storage.delete(key: _tokenKey);
      // La navigation sera gérée par GoRouter redirect
    }
    handler.next(err);
  }
}