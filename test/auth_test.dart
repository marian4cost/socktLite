import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stocklite/features/auth/data/auth_remote_datasource.dart';

void main() {
  test('login e perfil usam endpoints e token corretos', () async {
    final dio = Dio();
    addTearDown(dio.close);
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          if (request.path == '/auth/login') {
            expect(request.method, 'POST');
            handler.resolve(
              Response(
                requestOptions: request,
                data: {'accessToken': 'jwt-teste'},
              ),
            );
          } else {
            expect(request.path, '/auth/me');
            expect(request.headers['Authorization'], 'Bearer jwt-teste');
            handler.resolve(
              Response(
                requestOptions: request,
                data: {'id': 1, 'username': 'teste'},
              ),
            );
          }
        },
      ),
    );
    final source = AuthRemoteDataSource(dio);
    final token = await source.login('teste', 'senha');
    expect((await source.profile(token)).username, 'teste');
  });
}
