import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sessionStorageProvider = Provider<SessionStorage>(
  (ref) => SessionStorage(SharedPreferencesAsync()),
);

/// Contrato de leitura, gravação e remoção do token para a etapa de login.
class SessionStorage {
  SessionStorage(this._preferences);

  static const _tokenKey = 'stocklite.access_token';
  final SharedPreferencesAsync _preferences;

  Future<String?> readToken() => _preferences.getString(_tokenKey);

  Future<void> saveToken(String token) =>
      _preferences.setString(_tokenKey, token);

  Future<void> clearToken() => _preferences.remove(_tokenKey);
}
