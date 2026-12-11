// Mostro a lista do estoque e busco por nome, categoria ou descrição entre os
// itens carregados. Ao tocar num item, abro a edição. Para excluir, peço
// confirmação.

// No roteiro — Busque por papelaria para encontrar o Caderno. Toque nele para
// editar ou use o menu para excluir. Ao cancelar a confirmação, o item
// permanece.

// informações que aparecem na minha página de estoque

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/widgets/product_image.dart';
import '../../../core/widgets/status_view.dart';
import '../domain/local_product.dart';
import 'inventory_viewmodel.dart';

class InventoryPage extends ConsumerStatefulWidget {
  /// Cria a página de consulta e gerenciamento do estoque local.
  const InventoryPage({super.key});

  @override
  /// Cria o estado que mantém a pesquisa e o bloqueio de exclusão.
  ConsumerState<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends ConsumerState<InventoryPage> {
  String _search = '';
  int? _deletingId;

  /// Pede confirmação antes de excluir e informa sucesso ou falha, liberando o bloqueio ao terminar.
  Future<void> _confirmDeletion(LocalProduct product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir do estoque?'),
        content: Text('O produto “${product.name}” será excluído.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    // Fechar ou cancelar o diálogo não autoriza remover o produto.
    if (!mounted || confirmed != true) return;

    // Bloqueia os botões e o toque de edição enquanto a exclusão está em andamento.
    setState(() => _deletingId = product.id);
    try {
      await ref.read(inventoryViewModelProvider.notifier).delete(product.id!);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Produto excluído.')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível excluir o produto.')),
      );
    } finally {
      // Libera as interações tanto no sucesso quanto na falha.
      if (mounted) setState(() => _deletingId = null);
    }
  }

  @override
  /// Observa o estoque e apresenta carregamento, falha, busca ou lista com ações por produto.
  Widget build(BuildContext context) {
    final products = ref.watch(inventoryViewModelProvider);
    final theme = Theme.of(context);
    final reais = NumberFormat.simpleCurrency(locale: 'pt_BR', name: 'BRL');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Meu estoque',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                onChanged: (value) => setState(() {
                  _search = value.toLowerCase().trim();
                }),
                decoration: const InputDecoration(
                  labelText: 'Buscar no estoque',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: products.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => StatusView(
              icon: Icons.storage_outlined,
              message: 'Não foi possível abrir o estoque.',
              onRetry: () => ref.invalidate(inventoryViewModelProvider),
            ),
            // O estoque pode estar vazio no banco ou conter itens que não combinam com a busca.
            data: (items) {
              if (items.isEmpty) {
                return const StatusView(
                  icon: Icons.inventory_2_outlined,
                  message: 'Estoque vazio. Use “Novo produto” para começar.',
                );
              }

              // A busca é local e verifica nome, categoria e descrição em minúsculas.
              final matches = items.where((product) {
                return [
                  product.name,
                  product.category,
                  product.description ?? '',
                ].any((value) => value.toLowerCase().contains(_search));
              }).toList();

              if (matches.isEmpty) {
                return const StatusView(
                  icon: Icons.search_off,
                  message: 'Nenhum produto corresponde à busca.',
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 88),
                itemCount: matches.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final product = matches[index];
                  return Card(
                    // Mantém a identidade de cada card mesmo depois de filtrar ou ordenar a lista.
                    key: ValueKey(product.id),
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox.square(
                          dimension: 48,
                          child: ProductImage(url: product.imageUrl),
                        ),
                      ),
                      title: Text(product.name),
                      subtitle: Text(
                        '${product.category} · ${reais.format(product.price)}\n'
                        '${product.quantity} un. em estoque',
                      ),
                      // Envia o produto para preencher o mesmo formulário usado no cadastro.
                      onTap: _deletingId != null
                          ? null
                          : () => Navigator.pushNamed<void>(
                              context,
                              AppRoutes.inventoryForm,
                              arguments: product,
                            ),
                      trailing: MenuAnchor(
                        builder: (context, controller, child) => IconButton(
                          onPressed: _deletingId != null
                              ? null
                              : () {
                                  if (controller.isOpen) {
                                    controller.close();
                                  } else {
                                    controller.open();
                                  }
                                },
                          tooltip: 'Ações de ${product.name}',
                          icon: const Icon(Icons.more_vert),
                        ),
                        menuChildren: [
                          MenuItemButton(
                            leadingIcon: const Icon(Icons.edit_outlined),
                            onPressed: () => Navigator.pushNamed<void>(
                              context,
                              AppRoutes.inventoryForm,
                              arguments: product,
                            ),
                            child: const Text('Editar'),
                          ),
                          MenuItemButton(
                            leadingIcon: const Icon(Icons.delete_outline),
                            onPressed: () => _confirmDeletion(product),
                            child: const Text('Excluir'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
