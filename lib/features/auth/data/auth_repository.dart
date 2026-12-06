import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/dio_error_handler.dart';
import '../../../core/storage/session_storage.dart';
import '../domain/user_session.dart';
import 'auth_remote_datasource.dart';

final authRepositoryProvider = Provider(
  (ref) => AuthRepository(
    AuthRemoteDataSource(ref.watch(apiClientProvider).dio),
    ref.watch(sessionStorageProvider),
  ),
);

class AuthRepository {
  AuthRepository(this.remote, this.storage);
  final AuthRemoteDataSource remote;
  final SessionStorage storage;

  Future<UserSession?> restore() async {
    final token = await storage.readToken();
    if (token == null) return null;
    try {
      // Também migra tokens de versões anteriores, validando-os online.
      final user = await remote.profile(token);
      await storage.saveValidatedSession(user);
      return user;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        if (await storage.readToken() == token) await storage.clearToken();
        return null;
      }
      if (isConnectionFailure(e) && _hasValidExpiry(token)) {
        final saved = await storage.readValidatedSession(token);
        if (saved != null) return saved;
      }
      rethrow;
    }
  }

  bool _hasValidExpiry(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return false;
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      ) as Map<String, dynamic>;
      final expiry = payload['exp'];
      return expiry is num &&
          expiry > DateTime.now().millisecondsSinceEpoch / 1000;
    } on FormatException {
      return false;
    } on TypeError {
      return false;
    }
  }

  Future<UserSession> login(String username, String password) async {
    final token = await remote.login(username, password);
    final user = await remote.profile(token);
    await storage.saveValidatedSession(user);
    return user;
  }

  Future<void> logout() => storage.clearToken();
}
