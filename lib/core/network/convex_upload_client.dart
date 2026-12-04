import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/env.dart';

class ConvexUploadResult {
  const ConvexUploadResult({
    required this.storageId,
    required this.url,
    required this.contentType,
    required this.size,
  });

  final String storageId;
  final String url;
  final String contentType;
  final int size;
}

class ConvexUploadException implements Exception {
  const ConvexUploadException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Uploads image bytes to the Convex HTTP action. The Firebase ID token is
/// verified by Convex, so anonymous uploads are rejected by the backend.
class ConvexUploadClient {
  ConvexUploadClient({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 30),
              sendTimeout: const Duration(minutes: 2),
              receiveTimeout: const Duration(minutes: 2),
              headers: const {'Accept': 'application/json'},
            ),
          );

  final Dio _dio;

  Future<ConvexUploadResult> uploadImage({
    required List<int> bytes,
    required String contentType,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw const ConvexUploadException('Sign in to upload photos.');
    }
    final token = await user.getIdToken(true);
    if (token == null || token.isEmpty) {
      throw const ConvexUploadException('Your session expired. Sign in again.');
    }

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '${Env.convexSiteUrl}/upload',
        data: Uint8List.fromList(bytes),
        options: Options(
          headers: {
            'Content-Type': contentType,
            'Authorization': 'Bearer $token',
          },
        ),
      );
      final data = response.data ?? <String, dynamic>{};
      final url = data['url']?.toString() ?? '';
      if (url.isEmpty) {
        throw const ConvexUploadException(
          'Storage did not return an image URL.',
        );
      }
      return ConvexUploadResult(
        storageId: data['storageId']?.toString() ?? '',
        url: url,
        contentType: data['contentType']?.toString() ?? contentType,
        size: int.tryParse(data['size']?.toString() ?? '') ?? bytes.length,
      );
    } on DioException catch (error) {
      final payload = error.response?.data;
      final message = payload is Map
          ? payload['error']?.toString()
          : error.message;
      throw ConvexUploadException(message ?? 'Photo upload failed.');
    }
  }

  void close() => _dio.close();
}

final convexUploadClientProvider = Provider<ConvexUploadClient>((ref) {
  final client = ConvexUploadClient();
  ref.onDispose(client.close);
  return client;
});
