// Leio e gravo os itens no SQLite. Se o produto chega sem ID, cadastro um novo.
// Com ID, atualizo a linha certa. Para excluir, uso o ID do item escolhido.

// No roteiro — O Caderno começa sem ID e ganha um ao ser cadastrado. Ao
// editar para 0 ou excluir, o banco usa o mesmo ID para achar a linha certa.

// crio/edito itens que estou gerando, salvo e leio no sqlite

import '../../../core/storage/database_helper.dart';
import '../domain/local_product.dart';

class InventoryLocalDataSource {
  /// Recebe o auxiliar compartilhado que abre o banco SQLite.
  const InventoryLocalDataSource(this._database);

  static const _table = 'local_products';
  final DatabaseHelper _database;

  /// Lista o estoque por nome, sem diferenciar maiúsculas, e converte as linhas em produtos.
  Future<List<LocalProduct>> list() async {
    final db = await _database.database;
    final rows = await db.query(_table, orderBy: 'name COLLATE NOCASE, id');
    return rows.map(LocalProduct.fromMap).toList();
  }

  /// Insere produtos sem id ou atualiza o registro existente; falha se a edição não encontrar o item.
  Future<void> save(LocalProduct product) async {
    final db = await _database.database;
    // O id ausente distingue um cadastro de uma edição.
    final id = product.id;
    if (id == null) {
      await db.insert(_table, product.toMap());
    } else {
      final changed = await db.update(
        _table,
        product.toMap(),
        where: 'id = ?',
        // O id preenche o marcador ? e limita a edição à linha selecionada.
        whereArgs: [id],
      );
      // Evita informar sucesso quando o produto já foi removido.
      if (changed == 0) {
        throw StateError('O produto não existe mais no estoque.');
      }
    }
  }

  /// Remove o registro pelo id usando parâmetro na condição SQL.
  Future<void> delete(int id) async {
    final db = await _database.database;
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }
}
