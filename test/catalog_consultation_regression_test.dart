import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stocklite/core/storage/database_helper.dart';
import 'package:stocklite/features/catalog/data/catalog_remote_datasource.dart';
import 'package:stocklite/features/catalog/data/catalog_repository.dart';

void main() {
  test('consulta disponível pela API sobrevive à falha de leitura das alterações locais', () async {
    sqfliteFfiInit();
    final database = DatabaseHelper(
      databaseFactoryFfiNoIsolate,
      databasePath: inMemoryDatabasePath,
    );
    final connection = await database.database;
    addTearDown(connection.close);
    await connection.execute('DROP TABLE catalog_changes');

    const json = {
      'id': 1,
      'title': 'Mesa',
      'price': 15,
      'category': 'furniture',
    };
    final dio = Dio();
    addTearDown(dio.close);
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          handler.resolve(
            Response(
              requestOptions: request,
              data: request.path == '/products/1'
                  ? json
                  : {
                      'products': [json],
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
    final catalog = await repository.list(search: '', category: null);
    expect(catalog.data.single.title, 'Mesa');
    expect(catalog.fromCache, isFalse);
    final details = await repository.details(catalog.data.single);
    expect(details.data.id, 1);
    expect(details.fromCache, isFalse);
  });
}
