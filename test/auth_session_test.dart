import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stocklite/app.dart';
import 'package:stocklite/core/navigation/app_routes.dart';
import 'package:stocklite/core/network/api_client.dart';
import 'package:stocklite/core/storage/database_helper.dart';
import 'package:stocklite/core/storage/session_storage.dart';
import 'package:stocklite/features/auth/data/auth_remote_datasource.dart';
import 'package:stocklite/features/auth/data/auth_repository.dart';
import 'package:stocklite/features/auth/domain/user_session.dart';
import 'package:stocklite/features/auth/presentation/auth_viewmodel.dart';

String jwt(int seconds) =>
    'header.${base64Url.encode(utf8.encode(jsonEncode({'exp': DateTime.now().millisecondsSinceEpoch ~/ 1000 + seconds})))}.signature';

void main() {
  late SessionStorage storage;
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    storage = SessionStorage(SharedPreferencesAsync());
  });

  AuthRepository repository({bool offline = false, bool unauthorized = false}) {
    final dio = Dio();
    addTearDown(dio.close);
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          if (offline || unauthorized) {
            handler.reject(
              DioException(
                requestOptions: request,
                type: offline
                    ? DioExceptionType.connectionError
                    : DioExceptionType.badResponse,
                response: unauthorized
                    ? Response(requestOptions: request, statusCode: 401)
                    : null,
              ),
            );
          } else {
            handler.resolve(
              Response(
                requestOptions: request,
                data: request.path == '/auth/login'
                    ? {'accessToken': jwt(3600)}
                    : {'id': 1, 'username': 'teste', 'firstName': 'Teste'},
              ),
            );
          }
        },
      ),
    );
    return AuthRepository(AuthRemoteDataSource(dio), storage);
  }

  test(
    'login, migração de token e logout persistem e removem perfil validado',
    () async {
      final repo = repository();
      final user = await repo.login('teste', 'senha');
      expect(
        (await storage.readValidatedSession(user.token))?.username,
        'teste',
      );
      await repo.logout();
      expect(await storage.readToken(), isNull);
      expect(await storage.readValidatedSession(user.token), isNull);
      await storage.saveToken(user.token);
      expect(await storage.readValidatedSession(user.token), isNull);
      expect((await repo.restore())?.username, 'teste');
      expect((await storage.readValidatedSession(user.token))?.id, 1);
    },
  );

  test(
    'reinício offline restaura perfil validado apenas com JWT não expirado',
    () async {
      final token = jwt(3600);
      await storage.saveValidatedSession(
        UserSession(1, 'teste', '', '', token),
      );
      // Uma nova instância representa a leitura das preferências no reinício.
      final restarted = AuthRepository(
        repository(offline: true).remote,
        SessionStorage(SharedPreferencesAsync()),
      );
      expect((await restarted.restore())?.username, 'teste');
      final expired = jwt(-60);
      await storage.saveValidatedSession(
        UserSession(1, 'teste', '', '', expired),
      );
      await expectLater(restarted.restore(), throwsA(isA<DioException>()));
      await storage.saveToken(token);
      await expectLater(restarted.restore(), throwsA(isA<DioException>()));
    },
  );

  test('perfil pertence ao token exato; 401 limpa toda a sessão', () async {
    final token = jwt(3600);
    await storage.saveValidatedSession(UserSession(1, 'teste', '', '', token));
    expect(await storage.readValidatedSession('outro-token'), isNull);
    expect(await repository(unauthorized: true).restore(), isNull);
    expect(await storage.readToken(), isNull);
    expect(await storage.readValidatedSession(token), isNull);
  });

  testWidgets('reabrir offline permite consultar o cache e abrir o estoque', (
    tester,
  ) async {
    sqfliteFfiInit();
    final database = DatabaseHelper(
      databaseFactoryFfiNoIsolate,
      databasePath: inMemoryDatabasePath,
    );
    addTearDown(() async => (await database.database).close());
    await database.saveCatalogCache([
      {'id': 1, 'title': 'Mesa salva', 'category': 'furniture', 'price': 15},
    ]);
    await storage.saveValidatedSession(
      UserSession(1, 'teste', '', '', jwt(3600)),
    );
    final client = ApiClient();
    addTearDown(client.close);
    client.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) => handler.reject(
          DioException(
            requestOptions: request,
            type: DioExceptionType.connectionError,
          ),
        ),
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionStorageProvider.overrideWithValue(
            SessionStorage(SharedPreferencesAsync()),
          ),
          databaseHelperProvider.overrideWithValue(database),
          apiClientProvider.overrideWithValue(client),
        ],
        child: const StockLiteApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mesa salva'), findsOneWidget);
    expect(find.textContaining('Sem conexão.'), findsOneWidget);

    await tester.tap(find.text('Estoque'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Novo produto'));
    await tester.pumpAndSettle();
    expect(find.text('Salvar produto'), findsOneWidget);
  });

  testWidgets('login, logout e 401 protegem rotas e exibem aviso', (
    tester,
  ) async {
    sqfliteFfiInit();
    final database = DatabaseHelper(
      databaseFactoryFfiNoIsolate,
      databasePath: inMemoryDatabasePath,
    );
    addTearDown(() async => (await database.database).close());
    final container = ProviderContainer(
      overrides: [
        sessionStorageProvider.overrideWithValue(storage),
        databaseHelperProvider.overrideWithValue(database),
      ],
    );
    addTearDown(container.dispose);
    final client = container.read(apiClientProvider);
    var unauthorized = false;
    final token = jwt(3600);
    client.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          if (unauthorized) {
            handler.reject(
              DioException(
                requestOptions: request,
                type: DioExceptionType.badResponse,
                response: Response(requestOptions: request, statusCode: 401),
              ),
              true,
            );
            return;
          }
          final Object data = switch (request.path) {
            '/auth/login' => {'accessToken': token},
            '/auth/me' => {'id': 1, 'username': 'teste'},
            '/products/categories' => <Object>[],
            _ => {'products': <Object>[]},
          };
          handler.resolve(
            Response(requestOptions: request, statusCode: 200, data: data),
          );
        },
      ),
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const StockLiteApp(),
      ),
    );
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.text('Entrar')))
        .pushNamed(AppRoutes.inventoryForm);
    await tester.pumpAndSettle();
    expect(find.text('Salvar produto'), findsNothing);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Usuário').last,
      'teste',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Senha').last,
      'senha',
    );
    await tester.tap(find.text('Entrar').last);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Sair'), findsOneWidget);
    await tester.tap(find.byTooltip('Sair'));
    await tester.pumpAndSettle();
    expect(find.text('Entrar'), findsOneWidget);
    expect(await storage.readToken(), isNull);
    expect(await storage.readValidatedSession(token), isNull);

    await tester.runAsync(
      () => container
          .read(authViewModelProvider.notifier)
          .login('teste', 'senha'),
    );
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byTooltip('Sair')))
        .pushNamed(AppRoutes.inventoryForm);
    await tester.pumpAndSettle();
    expect(find.text('Salvar produto'), findsOneWidget);
    unauthorized = true;
    await tester.runAsync(
      () => expectLater(
        client.dio.get<dynamic>('/products'),
        throwsA(isA<DioException>()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Salvar produto'), findsNothing);
    expect(find.text('Entrar'), findsOneWidget);
    expect(
      find.text('Sua sessão expirou. Entre novamente para continuar.'),
      findsOneWidget,
    );
    expect(await storage.readToken(), isNull);
    expect(await storage.readValidatedSession(token), isNull);
    unauthorized = false;
    await tester.runAsync(
      () => container
          .read(authViewModelProvider.notifier)
          .login('teste', 'senha'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sair'));
    await tester.pumpAndSettle();
    expect(
      find.text('Sua sessão expirou. Entre novamente para continuar.'),
      findsNothing,
    );
  });
}
