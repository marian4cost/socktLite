import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stocklite/core/storage/database_helper.dart';
import 'package:stocklite/features/catalog/data/catalog_remote_datasource.dart';
import 'package:stocklite/features/catalog/data/catalog_repository.dart';
import 'package:stocklite/features/catalog/domain/remote_product.dart';
import 'package:stocklite/features/favorites/data/favorites_local_datasource.dart';
import 'package:stocklite/features/favorites/domain/favorite_product.dart';

void main() {
  setUpAll(sqfliteFfiInit);
  late DatabaseHelper database;
  late CatalogRepository repository;
  late FavoritesLocalDataSource favorites;
  late Dio dio;
  late List<RequestOptions> requests;
  var failMutation = false;
  const originalJson = {
    'id': 1,
    'title': 'Mesa',
    'description': 'Mesa de madeira',
    'price': 100,
    'category': 'furniture',
    'thumbnail': 'mesa.jpg',
  };
  const edited = {
    'title': 'Celular',
    'price': 250,
    'category': 'smartphones',
    'thumbnail': 'celular.jpg',
  };

  setUp(() {
    database = DatabaseHelper(
      databaseFactoryFfiNoIsolate,
      databasePath: inMemoryDatabasePath,
    );
    addTearDown(() async => (await database.database).close());
    dio = Dio();
    addTearDown(dio.close);
    requests = [];
    failMutation = false;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          requests.add(request);
          if (failMutation && request.method != 'GET') {
            handler.reject(
              DioException(
                requestOptions: request,
                type: DioExceptionType.connectionError,
              ),
            );
            return;
          }
          final Map<String, dynamic> data = switch (request.method) {
            // DummyJSON sempre devolve o mesmo ID e não persiste as mutações.
            'POST' => {
              ...originalJson,
              ...request.data as Map<String, dynamic>,
              'id': 195,
            },
            'PUT' => {...originalJson, ...request.data as Map<String, dynamic>},
            'DELETE' => {'id': 1, 'isDeleted': true},
            _ =>
              request.path == '/products/1'
                  ? originalJson
                  : {
                      'products': [originalJson],
                    },
          };
          handler.resolve(
            Response(requestOptions: request, statusCode: 200, data: data),
          );
        },
      ),
    );
    repository = CatalogRepository(CatalogRemoteDataSource(dio), database);
    favorites = FavoritesLocalDataSource(database);
  });

  test('POSTs com ID repetido geram produtos locais distintos', () async {
    await repository.save(null, originalJson);
    await repository.save(null, {...originalJson, 'title': 'Outra mesa'});

    final changes = await database.catalogChanges();
    expect(changes.keys, unorderedEquals([-1, -2]));
    expect(changes[-1]!['id'], -1);
    expect(changes[-2]!['id'], -2);
    final products = (await repository.list(search: '', category: null)).data;
    expect(products.map((p) => p.id), unorderedEquals([1, -1, -2]));
    expect(await favorites.list(), isEmpty);
    expect(requests.where((r) => r.method == 'POST').map((r) => r.path), [
      '/products/add',
      '/products/add',
    ]);
  });

  test(
    'POSTs simultâneos reservam IDs locais sem sobrescrever produtos',
    () async {
      await database.database;
      await Future.wait([
        for (var index = 0; index < 12; index++)
          repository.save(null, {...originalJson, 'title': 'Produto $index'}),
      ]);

      final changes = await database.catalogChanges();
      expect(changes.length, 12);
      expect(
        changes.keys,
        unorderedEquals(List.generate(12, (index) => -index - 1)),
      );
      expect(
        changes.values.map((payload) => payload!['title']),
        unorderedEquals(List.generate(12, (index) => 'Produto $index')),
      );
      for (final entry in changes.entries) {
        expect(entry.value!['id'], entry.key);
      }
      expect(requests.where((request) => request.method == 'POST').length, 12);
    },
  );

  test('regressão: produto criado, favoritado e editado mantém resumo sincronizado', () async {
    await repository.save(null, originalJson);
    final created = RemoteProduct.fromJson(
      (await database.catalogChanges())[-1]!,
    );
    await favorites.toggle(FavoriteProduct.fromProduct(created));
    final requestsAfterCreate = requests.length;

    await repository.save(created, edited);
    final updated = (await repository.details(created)).data;
    expect(requests.length, requestsAfterCreate);
    expect(updated.id, -1);
    expect(updated.title, 'Celular');
    expect(
      (await favorites.list()).single.toMap(),
      FavoriteProduct.fromProduct(updated).toMap(),
    );
    final filtered = await repository.list(
      search: 'cel',
      category: 'smartphones',
    );
    expect(filtered.data.single.id, -1);
    expect(
      (await repository.list(
        search: 'mesa',
        category: 'furniture',
      )).data.where((p) => p.id == -1),
      isEmpty,
    );

    final requestsBeforeDelete = requests.length;
    await repository.delete(updated);
    expect(requests.length, requestsBeforeDelete);
    expect(await favorites.list(), isEmpty);
    expect((await database.catalogChanges())[-1], isNull);
    expect(
      (await repository.list(search: '', category: null)).data.map((p) => p.id),
      [1],
    );
  });

  test(
    'PUT e DELETE positivos mantêm overlay e favoritos apesar da API simulada',
    () async {
      final original = RemoteProduct.fromJson(originalJson);
      await favorites.toggle(FavoriteProduct.fromProduct(original));
      await repository.save(original, edited);
      expect(requests.last.method, 'PUT');
      expect(requests.last.path, '/products/1');
      final updated = (await repository.details(original)).data;
      expect(updated.title, 'Celular');
      expect(
        (await favorites.list()).single.toMap(),
        FavoriteProduct.fromProduct(updated).toMap(),
      );
      expect(
        (await repository.list(search: '', category: null)).data.single.title,
        'Celular',
      );

      await repository.delete(updated);
      expect(requests.last.method, 'DELETE');
      expect(requests.last.path, '/products/1');
      expect(await favorites.list(), isEmpty);
      expect((await repository.list(search: '', category: null)).data, isEmpty);
    },
  );

  test(
    'edição parcial preserva campos do favorito e não cria novos favoritos',
    () async {
      final original = RemoteProduct.fromJson(originalJson);
      await repository.save(original, {'title': 'Mesa nova'});
      expect(await favorites.list(), isEmpty);
      final updated = (await repository.details(original)).data;
      await favorites.toggle(FavoriteProduct.fromProduct(updated));
      await repository.save(updated, {'price': 150});
      final favorite = (await favorites.list()).single;
      expect(favorite.title, 'Mesa nova');
      expect(favorite.price, 150);
      expect(favorite.category, 'furniture');
      expect(favorite.thumbnail, 'mesa.jpg');
    },
  );

  test('falhas remotas não alteram catálogo nem favoritos', () async {
    final original = RemoteProduct.fromJson(originalJson);
    await favorites.toggle(FavoriteProduct.fromProduct(original));
    failMutation = true;
    await expectLater(
      repository.save(null, originalJson),
      throwsA(isA<DioException>()),
    );
    await expectLater(
      repository.save(original, edited),
      throwsA(isA<DioException>()),
    );
    await expectLater(
      repository.delete(original),
      throwsA(isA<DioException>()),
    );
    expect(await database.catalogChanges(), isEmpty);
    expect(
      (await favorites.list()).single.toMap(),
      FavoriteProduct.fromProduct(original).toMap(),
    );
  });

  test(
    'falha ao atualizar ou remover favorito reverte a alteração do catálogo',
    () async {
      await repository.save(null, originalJson);
      final original = RemoteProduct.fromJson(
        (await database.catalogChanges())[-1]!,
      );
      await favorites.toggle(FavoriteProduct.fromProduct(original));
      final db = await database.database;
      await db.execute('''
      CREATE TRIGGER reject_favorite_update BEFORE UPDATE ON favorites
      BEGIN SELECT RAISE(ABORT, 'favorite update failure'); END
    ''');
      await expectLater(
        repository.save(original, edited),
        throwsA(isA<DatabaseException>()),
      );
      expect((await database.catalogChanges())[-1], original.toJson());
      expect((await favorites.list()).single.title, original.title);
      await db.execute('''
      CREATE TRIGGER reject_favorite_delete BEFORE DELETE ON favorites
      BEGIN SELECT RAISE(ABORT, 'favorite delete failure'); END
    ''');
      await expectLater(
        repository.delete(original),
        throwsA(isA<DatabaseException>()),
      );
      expect((await database.catalogChanges())[-1], original.toJson());
      expect((await favorites.list()).single.title, original.title);
    },
  );
}
