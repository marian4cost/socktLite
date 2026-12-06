import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/navigation/app_routes.dart';
import '../../catalog/domain/remote_product.dart';
import 'favorites_viewmodel.dart';

class FavoriteButton extends ConsumerWidget {
  const FavoriteButton({super.key, required this.product});
  final RemoteProduct product;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(favoritesViewModelProvider);
    final selected =
        state.asData?.value.any((p) => p.productId == product.id) ?? false;
    return IconButton(
      tooltip: selected ? 'Remover favorito' : 'Favoritar',
      icon: Icon(selected ? Icons.favorite : Icons.favorite_border),
      onPressed: state.isLoading
          ? null
          : () async {
              try {
                await ref
                    .read(favoritesViewModelProvider.notifier)
                    .toggleFavorite(product);
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Não foi possível alterar favorito.'),
                    ),
                  );
                }
              }
            },
    );
  }
}

class FavoritesPage extends ConsumerWidget {
  const FavoritesPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(favoritesViewModelProvider)
      .when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(favoritesViewModelProvider),
            child: const Text('Tentar novamente'),
          ),
        ),
        data: (items) => items.isEmpty
            ? const Center(child: Text('Nenhum favorito.'))
            : ListView.builder(
                itemCount: items.length,
                itemBuilder: (context, i) {
                  final p = items[i].toPreview();
                  return ListTile(
                    title: Text(p.title),
                    subtitle: Text('USD ${p.price.toStringAsFixed(2)}'),
                    trailing: FavoriteButton(product: p),
                    onTap: () => Navigator.pushNamed(
                      context,
                      AppRoutes.productDetails,
                      arguments: p,
                    ),
                  );
                },
              ),
      );
}
