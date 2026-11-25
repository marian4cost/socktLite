import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/inventory_repository.dart';
import '../domain/local_product.dart';

final inventoryViewModelProvider =
    AsyncNotifierProvider<InventoryViewModel, List<LocalProduct>>(
      InventoryViewModel.new,
      retry: (count, error) => null,
    );

class InventoryViewModel extends AsyncNotifier<List<LocalProduct>> {
  @override
  Future<List<LocalProduct>> build() {
    return ref.watch(inventoryRepositoryProvider).list();
  }

  Future<void> save(LocalProduct product) async {
    await ref.read(inventoryRepositoryProvider).save(product);
    // A lista só muda depois que o SQLite confirma a gravação.
    ref.invalidateSelf();
  }

  Future<void> delete(int id) async {
    await ref.read(inventoryRepositoryProvider).delete(id);
    ref.invalidateSelf();
  }
}
