// Recebo o produto selecionado e consulto a ficha pelo ID. Se a conexão falhar,
// posso mostrar os dados que já vieram do card com um aviso.

// No roteiro — Toque em um card de phone. A página recebe o ID e busca a
// ficha. Se a rede falhar, pode mostrar os dados que já vieram do card.

// página de descrição mais aprofundada do meu produto

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/network/dio_error_handler.dart';
import '../../../core/widgets/product_image.dart';
import '../../../core/widgets/status_view.dart';
import '../domain/remote_product.dart';
import 'catalog_viewmodel.dart';
import 'remote_product_form_page.dart';
import '../../favorites/presentation/favorites_page.dart';
import 'offline_notice.dart';

class ProductDetailsPage extends ConsumerWidget {
  /// Recebe a prévia selecionada no catálogo para consultar e apresentar sua ficha.
  const ProductDetailsPage({super.key, required this.preview});

  final RemoteProduct preview;

  @override
  /// Observa os detalhes e apresenta progresso, erro ou ficha, sinalizando dados offline.
  Widget build(BuildContext context, WidgetRef ref) {
    // A consulta de detalhes parte do produto que o usuário tocou na lista.
    final provider = catalogDetailsProvider(preview);
    final theme = Theme.of(context);
    final dollars = NumberFormat.simpleCurrency(locale: 'pt_BR', name: 'USD');

    return Scaffold(
      appBar: AppBar(title: const Text('Detalhes do produto')),
      body: ref
          .watch(provider)
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => StatusView(
              icon: Icons.error_outline,
              message: readableError(error),
              onRetry: () => ref.invalidate(provider),
            ),
            data: (result) {
              // Usa o produto escolhido pelo repositório, que pode ser a prévia em caso de falha de rede.
              final product = result.data;
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 700),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                    children: [
                      if (result.fromCache) const OfflineNotice(),
                      Wrap(
                        children: [
                          FavoriteButton(product: product),
                          IconButton(
                            tooltip: 'Editar',
                            icon: const Icon(Icons.edit),
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    RemoteProductFormPage(product: product),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Excluir',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              final confirmed = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Excluir produto?'),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(ctx, false),
                                      child: const Text('Cancelar'),
                                    ),
                                    FilledButton(
                                      onPressed: () => Navigator.pop(ctx, true),
                                      child: const Text('Excluir'),
                                    ),
                                  ],
                                ),
                              );
                              if (confirmed != true || !context.mounted) return;
                              try {
                                await ref
                                    .read(catalogMutationProvider)
                                    .delete(product);
                                if (context.mounted) Navigator.pop(context);
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(readableError(e))),
                                  );
                                }
                              }
                            },
                          ),
                        ],
                      ),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: SizedBox(
                          height: 240,
                          child: ProductImage(url: product.thumbnail),
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        product.title,
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        dollars.format(product.price),
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Chip(
                            label: Text(product.category.replaceAll('-', ' ')),
                          ),
                          Chip(label: Text('${product.stock} em estoque')),
                          if (product.brand case final brand?)
                            Chip(label: Text(brand)),
                          if (product.rating case final rating?)
                            Chip(
                              label: Text('★ ${rating.toStringAsFixed(1)} / 5'),
                            ),
                          if (product.discountPercentage case final discount?)
                            Chip(
                              label: Text(
                                '${discount.toStringAsFixed(1)}% de desconto',
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        product.description,
                        style: theme.textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
    );
  }
}
