// Guardo o token e o perfil no celular. Quando o app abre de novo, o módulo de
// login pode usar esses dados para tentar recuperar a sessão.

// faz a conexão do meu usuário ao app

// No roteiro — Faço o login com internet antes dos testes. O token e o perfil
// ficam salvos no celular para o app tentar recuperar a sessão ao reabrir.

// login do meu usuário

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/domain/user_session.dart';

// O Riverpod fornece o SessionStorage para quem precisa dos dados da sessão.
final sessionStorageProvider = Provider<SessionStorage>(
  (ref) => SessionStorage(SharedPreferencesAsync()),
);

/// Lê, grava e apaga os dados de sessão salvos no dispositivo.
class SessionStorage {
  SessionStorage(this._preferences);

  // Cada chave é o nome usado para encontrar um dado salvo.
  static const _tokenKey = 'stocklite.access_token';
  static const _profileKey = 'stocklite.validated_profile';
  final SharedPreferencesAsync _preferences;

  // Procura o token salvo. Se não encontrar, devolve null.
  Future<String?> readToken() => _preferences.getString(_tokenKey);

  // Apaga o perfil antigo antes de guardar o token.
  Future<void> saveToken(String token) async {
    await _preferences.remove(_profileKey);
    await _preferences.setString(_tokenKey, token);
  }

  // Guarda o token e salva em JSON o perfil que a API já validou.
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

  // Recupera o perfil salvo apenas se ele pertencer ao mesmo token.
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

  // Apaga o token e o perfil, como ao sair da conta.
  Future<void> clearToken() async {
    await _preferences.remove(_profileKey);
    await _preferences.remove(_tokenKey);
  }
}
