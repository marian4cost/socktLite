import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/widgets/product_image.dart';
import '../../../core/widgets/status_view.dart';
import '../domain/local_product.dart';
import 'inventory_viewmodel.dart';

class InventoryPage extends ConsumerStatefulWidget {
  const InventoryPage({super.key});

  @override
  ConsumerState<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends ConsumerState<InventoryPage> {
  String _search = '';
  int? _deletingId;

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
    if (!mounted || confirmed != true) return;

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
      if (mounted) setState(() => _deletingId = null);
    }
  }

  @override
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
            data: (items) {
              if (items.isEmpty) {
                return const StatusView(
                  icon: Icons.inventory_2_outlined,
                  message: 'Estoque vazio. Use “Novo produto” para começar.',
                );
              }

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
