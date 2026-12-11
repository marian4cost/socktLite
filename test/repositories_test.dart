// Nos testes, simulo falta de internet para conferir a cópia salva do catálogo.
// Também reabro o banco para verificar que o estoque ficou gravado.

// No roteiro — Este teste automatizado repete a ideia de cortar a rede depois
// da consulta. Também reabre o banco para conferir se o Caderno ficou
// gravado.



import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stocklite/core/storage/database_helper.dart';
import 'package:stocklite/features/catalog/data/catalog_remote_datasource.dart';
import 'package:stocklite/features/catalog/data/catalog_repository.dart';
import 'package:stocklite/features/inventory/data/inventory_local_datasource.dart';
import 'package:stocklite/features/inventory/data/inventory_repository.dart';
import 'package:stocklite/features/inventory/domain/local_product.dart';

void main() {
  // Inicializa SQLite de verdade para rodar os testes fora do Android.
  setUpAll(sqfliteFfiInit);

  test(
    'consulta remota filtrada preserva o cache completo para uso offline',
    () async {
      final database = DatabaseHelper(
        databaseFactoryFfiNoIsolate,
        databasePath: inMemoryDatabasePath,
      );
      addTearDown(() async => (await database.database).close());

      final dio = Dio();
      addTearDown(dio.close);
      var offline = false;
      final requests = <RequestOptions>[];
      const products = [
        {'id': 1, 'title': 'Mesa', 'category': 'furniture', 'price': 100},
        {'id': 2, 'title': 'Celular', 'category': 'smartphones', 'price': 200},
      ];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            // Anota a requisição e simula a rede sem depender da disponibilidade da API.
            requests.add(request);
            if (offline) {
              handler.reject(
                DioException(
                  requestOptions: request,
                  type: DioExceptionType.connectionError,
                ),
              );
              return;
            }

            handler.resolve(
              Response(
                requestOptions: request,
                statusCode: 200,
                data: {
                  'products': request.path.endsWith('/search')
                      ? [products.last]
                      : products,
                },
              ),
            );
          },
        ),
      );

      final repository = CatalogRepository(
        CatalogRemoteDataSource(dio),
        database,
      );
      // A lista completa preenche o cache. A busca seguinte não deve substituí-la.
      final full = await repository.list(search: '', category: null);
      expect(full.data.length, 2);
      expect(full.fromCache, isFalse);
      expect(requests.last.path, '/products');
      expect(requests.last.queryParameters['limit'], 0);

      final search = await repository.list(search: 'Celular', category: null);
      expect(search.data.single.title, 'Celular');
      expect(requests.last.path, '/products/search');
      expect(requests.last.queryParameters['q'], 'Celular');

      // Força a leitura offline e confirma que o cache ainda contém a lista completa.
      offline = true;
      final categorized = await repository.list(
        search: 'mes',
        category: 'furniture',
      );
      expect(categorized.data.single.title, 'Mesa');
      expect(categorized.fromCache, isTrue);
      expect((await repository.categories()).data.map((item) => item.slug), [
        'furniture',
        'smartphones',
      ]);
      expect((await repository.details(full.data.first)).fromCache, isTrue);
    },
  );

  test(
    'estoque persiste em disco, atualiza por ID e rejeita preço inválido',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'stocklite_test_',
      );
      addTearDown(() => directory.delete(recursive: true));
      final filename = path.join(directory.path, 'stocklite.db');
      final initialDatabase = DatabaseHelper(
        databaseFactoryFfi,
        databasePath: filename,
      );
      final first = InventoryRepository(
        InventoryLocalDataSource(initialDatabase),
      );

      await first.save(
        const LocalProduct(
          name: 'Caderno',
          category: 'Papelaria',
          price: 12.5,
          quantity: 3,
        ),
      );
      final original = (await first.list()).single;
      await (await initialDatabase.database).close();

      // Reabre o mesmo arquivo para comprovar que os dados ficaram em disco.
      final reopened = DatabaseHelper(
        databaseFactoryFfi,
        databasePath: filename,
      );
      addTearDown(() async => (await reopened.database).close());
      final second = InventoryRepository(InventoryLocalDataSource(reopened));
      final persisted = (await second.list()).single;
      expect(persisted.id, original.id);
      expect(persisted.price, 12.5);

      expect(
        () => second.save(
          const LocalProduct(
            name: 'Inválido',
            category: 'Papelaria',
            price: double.infinity,
            quantity: 0,
          ),
        ),
        // A validação do repositório é exercitada diretamente, sem formulário.
        throwsArgumentError,
      );
      await second.save(
        LocalProduct(
          id: persisted.id,
          name: persisted.name,
          category: persisted.category,
          price: persisted.price,
          quantity: 0,
        ),
      );
      expect((await second.list()).single.quantity, 0);
      await second.delete(persisted.id!);
      expect(await second.list(), isEmpty);
    },
  );
}
