// Confiro nome, categoria, preço maior que zero e quantidade a partir de zero.
// Se os dados estiverem válidos, encaminho o item para gravação.

// No roteiro — No exemplo do Caderno, nome e categoria precisam estar
// preenchidos. O preço 12,50 passa, e a edição para 0 unidades também passa.

// verificações para passar informações válidas quando to adicionando um novo produto

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/database_helper.dart';
import '../domain/local_product.dart';
import 'inventory_local_datasource.dart';

/// Monta o repositório com a fonte SQLite e observa a dependência do banco.
final inventoryRepositoryProvider = Provider<InventoryRepository>((ref) {
  return InventoryRepository(
    InventoryLocalDataSource(ref.watch(databaseHelperProvider)),
  );
});

class InventoryRepository {
  /// Recebe a fonte local responsável pelas operações no SQLite.
  const InventoryRepository(this._local);

  final InventoryLocalDataSource _local;

  /// Encaminha a consulta dos produtos à fonte local.
  Future<List<LocalProduct>> list() => _local.list();

  /// Valida os dados antes de salvar, mesmo quando o chamador não usa o formulário.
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
    // Com os dados validados, a fonte local decide entre inserir e atualizar.
    return _local.save(product);
  }

  /// Encaminha à fonte local a exclusão do identificador informado.
  Future<void> delete(int id) => _local.delete(id);
}
