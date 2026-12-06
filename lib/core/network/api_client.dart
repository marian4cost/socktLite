import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/session_storage.dart';

final sessionExpiredProvider = NotifierProvider<SessionExpired, int>(
  SessionExpired.new,
);

class SessionExpired extends Notifier<int> {
  @override
  int build() => 0;
  void notify() => state++;
  void clear() => state = 0;
}

final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.watch(sessionStorageProvider);
  final client = ApiClient();
  client.dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        try {
          if (options.path != '/auth/login') {
            final token = await storage.readToken();
            if (token != null) {
              options.headers.putIfAbsent(
                'Authorization',
                () => 'Bearer $token',
              );
            }
          }
          handler.next(options);
        } catch (e) {
          handler.reject(DioException(requestOptions: options, error: e));
        }
      },
      onError: (error, handler) async {
        try {
          if (error.response?.statusCode == 401 &&
              error.requestOptions.path != '/auth/login') {
            final token = await storage.readToken();
            if (token != null &&
                error.requestOptions.headers['Authorization'] ==
                    'Bearer $token') {
              await storage.clearToken();
              ref.read(sessionExpiredProvider.notifier).notify();
            }
          }
        } finally {
          handler.next(error);
        }
      },
    ),
  );
  ref.onDispose(client.close);
  return client;
});

/// Centraliza a URL, os prazos e os logs de todas as requisições.
class ApiClient {
  ApiClient()
    : dio = Dio(
        BaseOptions(
          baseUrl: 'https://dummyjson.com',
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 12),
          responseType: ResponseType.json,
        ),
      ) {
    if (kDebugMode) {
      dio.interceptors.add(
        InterceptorsWrapper(
          onResponse: (response, handler) {
            debugPrint(
              '${response.requestOptions.method} '
              '${response.requestOptions.path} → ${response.statusCode}',
            );
            handler.next(response);
          },
          onError: (error, handler) {
            debugPrint(
              '${error.requestOptions.method} '
              '${error.requestOptions.path} → ${error.type.name}',
            );
            handler.next(error);
          },
        ),
      );
    }
  }

  final Dio dio;

  void close() => dio.close(force: true);
}
