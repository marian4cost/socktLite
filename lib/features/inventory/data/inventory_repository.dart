import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/database_helper.dart';
import '../domain/local_product.dart';
import 'inventory_local_datasource.dart';

final inventoryRepositoryProvider = Provider<InventoryRepository>((ref) {
  return InventoryRepository(
    InventoryLocalDataSource(ref.watch(databaseHelperProvider)),
  );
});

class InventoryRepository {
  const InventoryRepository(this._local);

  final InventoryLocalDataSource _local;

  Future<List<LocalProduct>> list() => _local.list();

  Future<void> save(LocalProduct product) {
    // Mantém as mesmas regras de cadastro para qualquer chamador.
    if (product.name.trim().isEmpty ||
        product.category.trim().isEmpty ||
        !product.price.isFinite ||
        product.price <= 0 ||
        product.quantity < 0) {
      throw ArgumentError(
        'Preencha nome, categoria, preço e quantidade válidos.',
      );
    }
    return _local.save(product);
  }

  Future<void> delete(int id) => _local.delete(id);
}
