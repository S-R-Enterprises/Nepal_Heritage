import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../features/gems/data/gems_api.dart';
import '../../features/gems/data/local/database_provider.dart';
import '../../features/gems/data/queue_repository.dart';
import '../../features/gems/data/sync_service.dart';
import '../../firebase_options.dart';
import '../config/env.dart';
import '../network/convex_upload_client.dart';

/// A background isolate shares no memory with the app, so it rebuilds its own
/// Firebase app, Dio client and database handle before running a sync.
Future<SyncService> buildSyncServiceForBackground() async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }

  final database = await openGemDatabase();
  final queue = QueueRepository(database);

  final dio = Dio(
    BaseOptions(
      baseUrl: Env.apiBaseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 60),
      sendTimeout: const Duration(seconds: 30),
      headers: const {'Accept': 'application/json'},
    ),
  );
  dio.interceptors.add(_BackgroundTokenInterceptor());
  final api = GemsApi(dio);

  return SyncService(
    queue,
    api,
    ConvexUploadClient(),
    // Use the same resolver as the queue database so a fallback isolate never
    // looks for photos in a different directory from the foreground app.
    documentsDirectory: () async => (await gemStorageDirectory()).parent,
  );
}

class _BackgroundTokenInterceptor extends Interceptor {
  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final token = await FirebaseAuth.instance.currentUser?.getIdToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    } on Object {
      // The API will answer 401; the queue backs off and retries later.
    }
    handler.next(options);
  }
}
