import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/domain/user_session.dart';

// Centraliza o acesso às preferências assíncronas da sessão.
final sessionStorageProvider = Provider<SessionStorage>(
  (ref) => SessionStorage(SharedPreferencesAsync()),
);

/// Persiste apenas perfis já validados pela API, vinculados ao token exato.
class SessionStorage {
  // Recebe o armazenamento usado para persistir a sessão.
  SessionStorage(this._preferences);

  // A chave tem um prefixo próprio para identificar a preferência do StockLite.
  static const _tokenKey = 'stocklite.access_token';
  static const _profileKey = 'stocklite.validated_profile';
  final SharedPreferencesAsync _preferences;

  // Retorna null quando ainda não há token gravado.
  Future<String?> readToken() => _preferences.getString(_tokenKey);

  // Grava o token e, desde a etapa 4, descarta o perfil anterior.
  Future<void> saveToken(String token) async {
    await _preferences.remove(_profileKey);
    // Espera a gravação terminar antes de sinalizar sucesso ao chamador.
    await _preferences.setString(_tokenKey, token);
  }

  Future<void> saveValidatedSession(UserSession session) async {
    await saveToken(session.token);
    await _preferences.setString(
      _profileKey,
      jsonEncode({
        'token': session.token,
        'id': session.id,
        'username': session.username,
        'email': session.email,
        'firstName': session.firstName,
      }),
    );
  }

  Future<UserSession?> readValidatedSession(String token) async {
    final raw = await _preferences.getString(_profileKey);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      if (json['token'] != token) return null;
      return UserSession.fromJson(json, token);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  // Remove o token e, desde a etapa 4, também o perfil salvo.
  Future<void> clearToken() async {
    await _preferences.remove(_profileKey);
    await _preferences.remove(_tokenKey);
  }
}
