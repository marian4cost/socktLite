import 'package:dio/dio.dart';

import '../domain/user_session.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this.dio);
  final Dio dio;
  Future<String> login(String username, String password) async {
    final response = await dio.post<Map<String, dynamic>>(
      '/auth/login',
      data: {'username': username, 'password': password},
    );
    return response.data!['accessToken'] as String;
  }

  Future<UserSession> profile(String token) async {
    final response = await dio.get<Map<String, dynamic>>(
      '/auth/me',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
    return UserSession.fromJson(response.data!, token);
  }
}
