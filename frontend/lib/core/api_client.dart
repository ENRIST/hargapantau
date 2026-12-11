import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'constants.dart';

/// Exception seragam yang memetakan respons error JSON `{ "message", "errors" }` backend.
class ApiException implements Exception {
  ApiException({
    required this.message,
    this.statusCode,
    this.errors = const [],
  });

  final String message;
  final int? statusCode;
  final List<String> errors;

  String get detailedMessage {
    if (errors.isEmpty) return message;
    return '$message\n• ${errors.join('\n• ')}';
  }

  @override
  String toString() => message;
}

/// Klien HTTP berbasis Dio dengan interceptor JWT otomatis dan penanganan 401 (FR-05).
class ApiClient {
  ApiClient({
    String? baseUrl,
    FlutterSecureStorage? storage,
  })  : _storage = storage ?? const FlutterSecureStorage(),
        _dio = Dio(
          BaseOptions(
            baseUrl: baseUrl ?? _resolveBaseUrl(),
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 15),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          ),
        ) {
    _setupInterceptors();
  }

  static const String _tokenStorageKey = 'hargapantau_jwt_token';

  final Dio _dio;
  final FlutterSecureStorage _storage;
  String? _cachedToken;

  /// Callback yang dipicu ketika server mengembalikan HTTP 401 (token kedaluwarsa/tidak valid).
  VoidCallback? onUnauthorized;

  Dio get dio => _dio;

  static String _resolveBaseUrl() {
    try {
      final envUrl = dotenv.env['BASE_URL'];
      if (envUrl != null && envUrl.trim().isNotEmpty) {
        return envUrl.trim();
      }
    } catch (_) {
      // Fallback jika dotenv belum dimuat pada lingkungan pengujian widget.
    }
    return AppConstants.defaultBaseUrl;
  }

  Future<void> saveToken(String token) async {
    _cachedToken = token;
    try {
      await _storage.write(key: _tokenStorageKey, value: token);
    } catch (_) {
      // Abaikan error storage pada lingkungan test tanpa binding plugin.
    }
  }

  Future<String?> readToken() async {
    if (_cachedToken != null && _cachedToken!.isNotEmpty) {
      return _cachedToken;
    }
    try {
      _cachedToken = await _storage.read(key: _tokenStorageKey);
    } catch (_) {
      _cachedToken = null;
    }
    return _cachedToken;
  }

  Future<void> clearToken() async {
    _cachedToken = null;
    try {
      await _storage.delete(key: _tokenStorageKey);
    } catch (_) {
      // Abaikan error storage pada lingkungan test.
    }
  }

  void _setupInterceptors() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await readToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final statusCode = error.response?.statusCode;
          final requestPath = error.requestOptions.path;
          final isAuthEndpoint = requestPath.contains('/auth/login') ||
              requestPath.contains('/auth/register');

          if (statusCode == 401 && !isAuthEndpoint) {
            await clearToken();
            onUnauthorized?.call();
          }

          handler.next(error);
        },
      ),
    );
  }

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await _dio.get<T>(path, queryParameters: queryParameters);
    } on DioException catch (e) {
      throw parseDioException(e);
    }
  }

  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
      );
    } on DioException catch (e) {
      throw parseDioException(e);
    }
  }

  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
  }) async {
    try {
      return await _dio.put<T>(path, data: data);
    } on DioException catch (e) {
      throw parseDioException(e);
    }
  }

  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
  }) async {
    try {
      return await _dio.patch<T>(path, data: data);
    } on DioException catch (e) {
      throw parseDioException(e);
    }
  }

  Future<Response<T>> delete<T>(String path) async {
    try {
      return await _dio.delete<T>(path);
    } on DioException catch (e) {
      throw parseDioException(e);
    }
  }

  /// Memetakan DioException menjadi ApiException berbahasa Indonesia yang jelas.
  static ApiException parseDioException(DioException e) {
    final response = e.response;
    if (response != null) {
      final statusCode = response.statusCode;
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final message = (data['message'] ?? data['detail'] ?? 'Terjadi kesalahan pada server.')
            .toString();
        final rawErrors = data['errors'];
        final parsedErrors = <String>[];
        if (rawErrors is List) {
          for (final item in rawErrors) {
            if (item is Map && item['message'] != null) {
              parsedErrors.add(item['message'].toString());
            } else if (item != null) {
              parsedErrors.add(item.toString());
            }
          }
        }
        return ApiException(
          message: message,
          statusCode: statusCode,
          errors: parsedErrors,
        );
      }
      return ApiException(
        message: 'Permintaan gagal dengan kode status $statusCode.',
        statusCode: statusCode,
      );
    }

    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException(
          message: 'Waktu koneksi ke server habis. Periksa apakah backend FastAPI aktif.',
        );
      case DioExceptionType.connectionError:
        return ApiException(
          message:
              'Tidak dapat terhubung ke server backend (http://127.0.0.1:8000). Pastikan server FastAPI berjalan.',
        );
      default:
        return ApiException(
          message: 'Terjadi gangguan jaringan. Silakan coba lagi.',
        );
    }
  }
}
