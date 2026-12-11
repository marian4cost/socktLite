// Peço a lista do estoque ao repositório. Quando o banco termina de salvar ou
// excluir, peço ao Riverpod que carregue a lista novamente.

// No roteiro — Mude a quantidade do Caderno de 3 para 0. Quando o banco
// confirma, o Riverpod carrega a lista de novo. O mesmo acontece depois de
// excluir.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/inventory_repository.dart';
import '../domain/local_product.dart';

/// Expõe a lista assíncrona do estoque, sem novas tentativas automáticas após erro.
final inventoryViewModelProvider =
    AsyncNotifierProvider<InventoryViewModel, List<LocalProduct>>(
      InventoryViewModel.new,
      retry: (count, error) => null,
    );

class InventoryViewModel extends AsyncNotifier<List<LocalProduct>> {
  @override
  /// Carrega a lista e observa o repositório para reagir a mudanças da dependência.
  Future<List<LocalProduct>> build() {
    return ref.watch(inventoryRepositoryProvider).list();
  }

  /// Aguarda a gravação e invalida o estado para recarregar a lista confirmada pelo banco.
  Future<void> save(LocalProduct product) async {
    await ref.read(inventoryRepositoryProvider).save(product);
    // A lista só muda depois que o SQLite confirma a gravação.
    ref.invalidateSelf();
  }

  /// Aguarda a exclusão e recarrega o estoque; falhas são propagadas à tela.
  Future<void> delete(int id) async {
    // Uma falha ao excluir interrompe o fluxo e é tratada na tela.
    await ref.read(inventoryRepositoryProvider).delete(id);
    ref.invalidateSelf();
  }
}
