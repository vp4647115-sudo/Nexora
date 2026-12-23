import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';

/// Centralized user-facing error mapper.
/// Ensures no raw exceptions, stack traces, URLs, or internal details reach UI.
class NexoraErrorMapper {
  NexoraErrorMapper._();

  static const String genericServerError =
      'Something went wrong. Please try again.';
  static const String unauthorizedError = 'Please sign in again.';
  static const String forbiddenError =
      'You do not have permission to access this feature.';
  static const String notFoundError =
      'The requested information is unavailable.';
  static const String rateLimitError =
      'Too many attempts. Please try again later.';
  static const String timeoutError =
      'The connection is taking longer than expected.';
  static const String databaseError = 'Unable to load information right now.';
  static const String networkError = 'Please check your internet connection.';
  static const String invalidCredentialsError = 'Incorrect ID or password.';

  /// Converts any exception or HTTP status code into a safe, user-friendly string.
  static String toUserMessage(Object error) {
    if (error is DioException) {
      return fromDioException(error);
    }
    if (error is SocketException) {
      return networkError;
    }
    if (error is TimeoutException) {
      return timeoutError;
    }

    final raw = error.toString();
    final sanitized = sanitizeMessage(raw);
    if (sanitized != null) {
      return sanitized;
    }
    return genericServerError;
  }

  static String fromStatusCode(int? statusCode, {String? serverMessage}) {
    switch (statusCode) {
      case 400:
      case 422:
        final safe = sanitizeMessage(serverMessage ?? '');
        return safe ?? 'Please check the entered details and try again.';
      case 401:
        final lower = (serverMessage ?? '').toLowerCase();
        if (lower.contains('password') ||
            lower.contains('credential') ||
            lower.contains('invalid id') ||
            lower.contains('incorrect')) {
          return invalidCredentialsError;
        }
        return unauthorizedError;
      case 403:
        return forbiddenError;
      case 404:
        return notFoundError;
      case 429:
        return rateLimitError;
      default:
        if (statusCode != null && statusCode >= 500) {
          return genericServerError;
        }
        return genericServerError;
    }
  }

  static String fromDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return timeoutError;
      case DioExceptionType.connectionError:
        return networkError;
      case DioExceptionType.badCertificate:
        return 'Unable to establish a secure connection.';
      case DioExceptionType.cancel:
        return 'Request was cancelled.';
      case DioExceptionType.badResponse:
        final code = e.response?.statusCode;
        final data = e.response?.data;
        String? serverMsg;
        if (data is Map) {
          serverMsg = (data['message'] ?? data['error'])?.toString();
        }
        return fromStatusCode(code, serverMessage: serverMsg);
      case DioExceptionType.unknown:
        if (e.error is SocketException) {
          return networkError;
        }
        return networkError;
      default:
        return timeoutError;
    }
  }

  /// Strips or rejects messages containing internal/technical details.
  static String? sanitizeMessage(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    final lower = trimmed.toLowerCase();
    // Reject known technical/internal leakage patterns
    const technicalTokens = [
      'http://',
      'https://',
      'localhost',
      '127.0.0.1',
      '/api/',
      'supabase',
      'postgresql',
      'postgres',
      'prisma',
      'redis',
      'oauth',
      'service_role',
      'client_secret',
      'api_key',
      'otp_hmac',
      'bearer ',
      'jwt',
      'stacktrace',
      'exception:',
      'dioexception',
      'socketexception',
      'formatexception',
      'sqlstate',
      'typeerror',
      'nosuchmethoderror',
      '{',
      '}',
    ];
    for (final token in technicalTokens) {
      if (lower.contains(token)) {
        if (lower.contains('socket') || lower.contains('connection')) {
          return networkError;
        }
        if (lower.contains('sql') ||
            lower.contains('postgres') ||
            lower.contains('database')) {
          return databaseError;
        }
        return null;
      }
    }

    if (lower.contains('invalid login') ||
        lower.contains('invalid credentials') ||
        lower.contains('wrong password') ||
        lower.contains('incorrect id')) {
      return invalidCredentialsError;
    }
    if (lower.contains('timed out') || lower.contains('timeout')) {
      return timeoutError;
    }
    if (lower.contains('network') || lower.contains('internet')) {
      return networkError;
    }

    // Only allow short, clean human-readable messages
    if (trimmed.length > 140) {
      return genericServerError;
    }
    return trimmed;
  }
}
