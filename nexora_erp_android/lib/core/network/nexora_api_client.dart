import 'dart:io';
import 'package:dio/dio.dart';
import '../config/app_config.dart';
import '../storage/secure_session_storage.dart';

class NexoraApiException implements Exception {
  NexoraApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class NexoraApiClient {
  NexoraApiClient({required this._storage, Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: AppConfig.connectTimeout,
              receiveTimeout: AppConfig.receiveTimeout,
              validateStatus: (status) => status != null && status < 600,
            ),
          );

  final SecureSessionStorage _storage;
  final Dio _dio;

  Future<String> getBaseUrl() async {
    final custom = await _storage.getApiBaseUrl();
    return (custom != null && custom.isNotEmpty)
        ? custom
        : AppConfig.defaultApiBaseUrl;
  }

  Future<Map<String, String>> _authHeaders() async {
    final token = await _storage.getSessionToken();
    if (token == null || token.isEmpty) return const {};
    return {
      'Authorization': 'Bearer $token',
      // Legacy cookie compatibility when pointing to v13 D1 worker
      if (RegExp(r'^[a-f0-9]{64}$').hasMatch(token)) 'Cookie': 'nxsession=$token',
    };
  }

  void _extractSessionCookie(Headers headers) {
    final setCookies = headers['set-cookie'];
    if (setCookies == null) return;
    for (final raw in setCookies) {
      final match = RegExp(r'nxsession=([a-f0-9]{64})').firstMatch(raw);
      if (match != null) {
        _storage.setSessionToken(match.group(1));
        return;
      }
      if (raw.contains('nxsession=;') || raw.contains('Max-Age=0')) {
        _storage.setSessionToken(null);
      }
    }
  }

  Future<String> resolveLoginEmail({
    required String role,
    required String identifier,
  }) async {
    final base = await getBaseUrl();
    try {
      final res = await _dio.post<dynamic>(
        '$base/api/v1/auth/resolve-identifier',
        data: {'role': role, 'identifier': identifier.trim()},
      );
      final map = _decodeJsonMap(res);
      return map['email'].toString();
    } on DioException catch (e) {
      throw NexoraApiException(_friendlyDioError(e));
    }
  }

  Future<Map<String, dynamic>> getAuthenticatedProfile() async {
    final base = await getBaseUrl();
    try {
      final res = await _dio.get<dynamic>(
        '$base/api/v1/auth/me',
        options: Options(headers: await _authHeaders()),
      );
      return _decodeJsonMap(res);
    } on DioException catch (e) {
      throw NexoraApiException(_friendlyDioError(e));
    }
  }

  Future<void> registerDeviceToken({
    required String fcmToken,
    required String deviceId,
    String? appVersion,
  }) async {
    final base = await getBaseUrl();
    await _dio.post<dynamic>(
      '$base/api/v1/auth/device',
      data: {
        'fcmToken': fcmToken,
        'deviceId': deviceId,
        'appVersion': appVersion,
      },
      options: Options(headers: await _authHeaders()),
    );
  }

  Future<Map<String, dynamic>> createRazorpayOrder({
    required String feeType,
    required String referenceId,
    required String idempotencyKey,
  }) async {
    final base = await getBaseUrl();
    try {
      final res = await _dio.post<dynamic>(
        '$base/api/v1/payments/orders',
        data: {
          'feeType': feeType,
          'referenceId': referenceId,
          'idempotencyKey': idempotencyKey,
        },
        options: Options(headers: await _authHeaders()),
      );
      return _decodeJsonMap(res);
    } on DioException catch (e) {
      throw NexoraApiException(_friendlyDioError(e));
    }
  }

  Future<Map<String, dynamic>> verifyRazorpayPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    final base = await getBaseUrl();
    try {
      final res = await _dio.post<dynamic>(
        '$base/api/v1/payments/verify',
        data: {
          'razorpayOrderId': razorpayOrderId,
          'razorpayPaymentId': razorpayPaymentId,
          'razorpaySignature': razorpaySignature,
        },
        options: Options(headers: await _authHeaders()),
      );
      return _decodeJsonMap(res);
    } on DioException catch (e) {
      throw NexoraApiException(_friendlyDioError(e));
    }
  }

  Future<Map<String, dynamic>> fetchWorkspace() async {
    final base = await getBaseUrl();
    final headers = await _authHeaders();
    try {
      final response = await _dio.get<dynamic>(
        '$base/api/data',
        options: Options(headers: headers),
      );
      return _decodeJsonMap(response);
    } on DioException catch (e) {
      throw NexoraApiException(_friendlyDioError(e));
    }
  }

  Future<dynamic> postAction(String k, dynamic v) async {
    final base = await getBaseUrl();
    final headers = {
      ...await _authHeaders(),
      'Content-Type': 'application/json',
    };
    try {
      final response = await _dio.post<dynamic>(
        '$base/api/data',
        data: {'k': k, 'v': v},
        options: Options(headers: headers),
      );
      _extractSessionCookie(response.headers);
      if (k == 'logout') {
        await _storage.setSessionToken(null);
      }
      final data = response.data;
      if (response.statusCode != null && response.statusCode! >= 400) {
        final msg = (data is Map && data['error'] != null)
            ? data['error'].toString()
            : 'Request failed (${response.statusCode}).';
        throw NexoraApiException(msg, statusCode: response.statusCode);
      }
      return data;
    } on DioException catch (e) {
      throw NexoraApiException(_friendlyDioError(e));
    }
  }

  Future<Map<String, dynamic>> uploadMedia({
    required File file,
    required String name,
    required String audience,
    required String contentType,
    void Function(int sent, int total)? onProgress,
  }) async {
    final length = await file.length();
    if (length <= 0 || length > AppConfig.maxUploadBytes) {
      throw NexoraApiException('Choose a file up to 25 MB.');
    }
    final base = await getBaseUrl();
    final headers = {
      ...await _authHeaders(),
      'x-nexora-upload': '1',
      'Content-Type': contentType,
      'Content-Length': length.toString(),
    };
    final uri = Uri.parse('$base/api/data').replace(
      queryParameters: {'upload': '1', 'name': name, 'audience': audience},
    );
    try {
      final response = await _dio.postUri<dynamic>(
        uri,
        data: file.openRead(),
        options: Options(headers: headers),
        onSendProgress: onProgress,
      );
      return _decodeJsonMap(response);
    } on DioException catch (e) {
      throw NexoraApiException(_friendlyDioError(e));
    }
  }

  Future<void> downloadMedia({
    required String relativeOrAbsoluteUrl,
    required String savePath,
    void Function(int received, int total)? onProgress,
  }) async {
    final base = await getBaseUrl();
    final target = relativeOrAbsoluteUrl.startsWith('http')
        ? relativeOrAbsoluteUrl
        : '$base$relativeOrAbsoluteUrl';
    final headers = await _authHeaders();
    try {
      await _dio.download(
        target,
        savePath,
        options: Options(headers: headers),
        onReceiveProgress: onProgress,
      );
    } on DioException catch (e) {
      throw NexoraApiException(_friendlyDioError(e));
    }
  }

  Map<String, dynamic> _decodeJsonMap(Response<dynamic> response) {
    final status = response.statusCode ?? 500;
    final data = response.data;
    if (status >= 400) {
      final msg = (data is Map && (data['message'] != null || data['error'] != null))
          ? (data['message'] ?? data['error']).toString()
          : 'Server returned $status.';
      throw NexoraApiException(msg, statusCode: status);
    }
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    throw NexoraApiException('Unexpected response from server.');
  }

  String _friendlyDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Connection timed out. Please try again.';
      case DioExceptionType.connectionError:
        return 'Connection unavailable. Check your internet.';
      default:
        return 'Unable to reach NEXORA server.';
    }
  }
}
