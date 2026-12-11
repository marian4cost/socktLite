// Nos testes, simulo toques e digitação para conferir os detalhes do catálogo e
// o cadastro, a busca, a edição e a exclusão no estoque.
// No roteiro — Este teste automatizado reproduz a demonstração do estoque:
// formulário vazio, cadastro do Caderno, busca, edição para 0 e exclusão.

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stocklite/app.dart';
import 'package:stocklite/core/network/api_client.dart';
import 'package:stocklite/core/storage/database_helper.dart';
import 'package:stocklite/features/auth/domain/user_session.dart';
import 'package:stocklite/features/auth/presentation/auth_viewmodel.dart';

class TestAuth extends AuthViewModel {
  @override
  Future<UserSession?> build() async =>
      const UserSession(1, 'test', '', 'Teste', 'token');
}

void main() {
  testWidgets('consulta catálogo, alterna favorito e gerencia o estoque', (
    tester,
  ) async {
    final client = ApiClient();
    client.dio.interceptors.insert(
      0,
      InterceptorsWrapper(
        onRequest: (request, handler) {
          const product = {
            'id': 1,
            'title': 'Monitor de teste',
            'description': 'Tela para demonstração',
            'category': 'electronics',
            'price': 120,
          };
          final data = switch (request.path) {
            '/products/categories' => [
              {'slug': 'electronics', 'name': 'Eletrônicos'},
            ],
            '/products/1' => product,
            _ => {
              'products': [product],
            },
          };
          handler.resolve(
            Response(requestOptions: request, statusCode: 200, data: data),
          );
        },
      ),
    );
    addTearDown(client.close);

    sqfliteFfiInit();
    final database = DatabaseHelper(
      databaseFactoryFfiNoIsolate,
      databasePath: inMemoryDatabasePath,
    );
    addTearDown(() async => (await database.database).close());
    await tester.binding.setSurfaceSize(const Size(390, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(client),
          authViewModelProvider.overrideWith(TestAuth.new),
          databaseHelperProvider.overrideWithValue(database),
        ],
        child: const StockLiteApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Abre os detalhes a partir do card e confere a descrição retornada pelo cliente simulado.
    await tester.tap(find.text('Monitor de teste'));
    await tester.pumpAndSettle();
    expect(find.text('Tela para demonstração'), findsOneWidget);
    await tester.tap(find.byTooltip('Favoritar'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remover favorito'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Favoritos'));
    await tester.pumpAndSettle();
    expect(find.text('Monitor de teste'), findsOneWidget);
    await tester.tap(find.byTooltip('Remover favorito'));
    await tester.pumpAndSettle();
    expect(find.text('Nenhum favorito.'), findsOneWidget);

    // No estoque, o teste tenta enviar campos vazios antes de cadastrar um item válido.
    await tester.tap(find.text('Estoque'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Novo produto'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Salvar produto'));
    await tester.pumpAndSettle();
    expect(find.text('Campo obrigatório.'), findsNWidgets(2));

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nome'),
      'Caderno',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Categoria'),
      'Papelaria',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Preço'),
      '12,50',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Quantidade'),
      '3',
    );
    await tester.tap(find.text('Salvar produto'));
    await tester.pumpAndSettle();
    expect(find.text('Caderno'), findsOneWidget);
    expect(find.textContaining('3 un. em estoque'), findsOneWidget);

    // Abre a edição do mesmo registro e verifica que a quantidade zero é aceita.
    await tester.tap(find.text('Caderno'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Quantidade'),
      '0',
    );
    await tester.tap(find.text('Salvar produto'));
    await tester.pumpAndSettle();
    expect(find.textContaining('0 un. em estoque'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Buscar no estoque'),
      'balde',
    );
    await tester.pumpAndSettle();
    expect(find.text('Nenhum produto corresponde à busca.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Buscar no estoque'),
      'papelaria',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ações de Caderno'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();
    expect(find.text('Excluir do estoque?'), findsOneWidget);
    // Cancelar a confirmação preserva o item. O trecho seguinte confirma a exclusão.
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Caderno'), findsOneWidget);

    await tester.tap(find.byTooltip('Ações de Caderno'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();
    expect(find.text('Caderno'), findsNothing);
    expect(find.textContaining('Estoque vazio.'), findsOneWidget);
  });
}
