import 'dart:io';

import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';

class UploadSlot {
  const UploadSlot({
    required this.key,
    required this.url,
    required this.headers,
  });

  final String key;
  final String url;
  final Map<String, String> headers;
}

class GemCreateResult {
  const GemCreateResult({
    required this.statusCode,
    this.id,
    this.message,
  });

  final int statusCode;
  final String? id;
  final String? message;

  bool get isSuccess => statusCode == 200 || statusCode == 201;
  bool get isDuplicate => statusCode == 409;
  bool get isAccepted => isSuccess || isDuplicate;
}

/// The signed PUT URL outlived its 15-minute TTL (or was otherwise rejected).
/// The caller should request a fresh slot and retry the same photo.
class SignedUrlExpiredException implements Exception {
  const SignedUrlExpiredException();

  @override
  String toString() => 'SignedUrlExpiredException';
}

/// Talks to the app API. The injected Dio adds the Firebase ID token; the
/// signed PUT uses a separate Dio because the signature carries its own proof
/// and must not be sent with an Authorization header.
class GemsApi {
  GemsApi(this._dio, {Dio? uploadDio}) : _uploadDio = uploadDio ?? Dio();

  final Dio _dio;
  final Dio _uploadDio;

  Future<List<UploadSlot>> requestUploads(
    String localUuid,
    int count,
  ) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/gems/uploads',
        data: {
          'localUuid': localUuid,
          'count': count,
          'contentType': 'image/jpeg',
        },
      ),
    );
    final payload = _unwrap(response.data);
    final uploads = payload['uploads'];
    if (uploads is! List) {
      throw const FormatException('Missing uploads in response');
    }
    return uploads.whereType<Map<dynamic, dynamic>>().map((raw) {
      final headers = <String, String>{};
      final rawHeaders = raw['headers'];
      if (rawHeaders is Map) {
        rawHeaders.forEach((key, value) => headers[key.toString()] = value.toString());
      }
      if (!headers.containsKey(Headers.contentTypeHeader)) {
        headers[Headers.contentTypeHeader] = 'image/jpeg';
      }
      return UploadSlot(
        key: raw['key'].toString(),
        url: raw['url'].toString(),
        headers: headers,
      );
    }).toList();
  }

  Future<void> putPhoto(UploadSlot slot, File file) async {
    final length = await file.length();
    try {
      await _uploadDio.put<void>(
        slot.url,
        data: file.openRead(),
        options: Options(
          headers: {
            ...slot.headers,
            Headers.contentLengthHeader: length,
          },
          sendTimeout: const Duration(minutes: 2),
          receiveTimeout: const Duration(minutes: 2),
        ),
      );
    } on DioException catch (error) {
      // Storage rejects an expired signature with 403. Surface a specific
      // signal so the sync service can renew the slot instead of failing the
      // whole submission.
      if (error.response?.statusCode == 403) {
        throw const SignedUrlExpiredException();
      }
      final apiError = ApiException.fromDio(error);
      if (apiError.code == 'API_ERROR' && error.response != null) {
        throw ApiException(
          code: 'PHOTO_UPLOAD_FAILED',
          message: 'Photo upload failed (HTTP ${error.response!.statusCode}).',
          statusCode: error.response?.statusCode,
        );
      }
      throw apiError;
    }
  }

  Future<GemCreateResult> createGem(
    String localUuid,
    Map<String, dynamic> body,
  ) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/gems',
        data: body,
        options: Options(
          headers: {'Idempotency-Key': localUuid},
          validateStatus: (status) => status != null && status < 500,
        ),
      ),
    );
    final payload = _unwrap(response.data);
    return GemCreateResult(
      statusCode: response.statusCode ?? 0,
      id: _stringOrNull(payload['id']),
      message: _stringOrNull(payload['message'] ?? payload['code']),
    );
  }

  /// Editor decisions for this user's gems, from GET /gems/mine.
  Future<List<Map<String, dynamic>>> mine() async {
    final response = await _request<dynamic>(() => _dio.get<dynamic>('/gems/mine'));
    final payload = response.data;
    final list = payload is Map ? payload['data'] : payload;
    if (list is! List) return const [];
    return list
        .whereType<Map<dynamic, dynamic>>()
        .map((raw) => Map<String, dynamic>.from(raw))
        .toList();
  }

  /// Owner-only withdrawal of a gem that is still awaiting review.
  Future<void> deletePendingGem(String serverId) async {
    await _request<dynamic>(() => _dio.delete<dynamic>('/gems/$serverId'));
  }

  Future<Response<T>> _request<T>(Future<Response<T>> Function() call) async {
    try {
      return await call();
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  void close() => _uploadDio.close();

  Map<String, dynamic> _unwrap(dynamic data) {
    if (data is! Map) return <String, dynamic>{};
    final map = Map<String, dynamic>.from(data);
    final inner = map['data'];
    final flattened =
        inner is Map ? Map<String, dynamic>.from(inner) : map;
    // Error responses are shaped as { error: { code, message, details } }.
    final error = map['error'];
    if (error is Map) {
      final errorMap = Map<String, dynamic>.from(error);
      return <String, dynamic>{...flattened, ...errorMap};
    }
    return flattened;
  }

  String? _stringOrNull(Object? value) => value?.toString();
}
