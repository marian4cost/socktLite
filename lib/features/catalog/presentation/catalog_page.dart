// No Catálogo, mostro a busca por texto. Em Explorar, mostro os filtros de
// categoria e a ordenação. Nas duas abas, tocar no card abre os detalhes.

// No roteiro — Digite phone, abra um card e depois escolha uma categoria em
// Explorar. Esta página recebe essas ações e exibe o resultado.

// tela que renderiza os meus produtos

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/network/dio_error_handler.dart';
import '../../../core/widgets/product_image.dart';
import '../../../core/widgets/status_view.dart';
import '../domain/remote_product.dart';
import 'catalog_viewmodel.dart';
import '../../favorites/presentation/favorites_page.dart';
import 'offline_notice.dart';

enum CatalogOrder {
  original('Ordem do catálogo'),
  lowestPrice('Menor preço'),
  highestPrice('Maior preço'),
  bestRated('Melhor avaliação');

  /// Associa um rótulo legível a cada opção de ordenação do catálogo.
  const CatalogOrder(this.label);

  final String label;
}

class CatalogPage extends ConsumerStatefulWidget {
  /// Reutiliza a página entre catálogo com busca e exploração por categoria.
  const CatalogPage({super.key, this.explore = false});

  final bool explore;

  @override
  /// Cria o estado que guarda busca, categoria e ordem escolhidas pelo usuário.
  ConsumerState<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends ConsumerState<CatalogPage> {
  final _searchController = TextEditingController();
  Timer? _searchDelay;
  String _search = '';
  String? _category;
  CatalogOrder _order = CatalogOrder.original;

  @override
  /// Cancela a busca pendente e libera o controlador antes de remover a tela.
  void dispose() {
    _searchDelay?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  /// Espera uma pausa de 350 ms na digitação antes de atualizar a consulta de produtos.
  void _scheduleSearch(String text) {
    _searchDelay?.cancel();
    // Aguarda uma pausa na digitação para evitar um GET por tecla.
    _searchDelay = Timer(const Duration(milliseconds: 350), () {
      setState(() => _search = text.trim());
    });
  }

  /// Ordena uma cópia dos produtos para preservar a lista original do provider.
  List<RemoteProduct> _sortProducts(List<RemoteProduct> products) {
    final sorted = [...products];
    switch (_order) {
      case CatalogOrder.original:
        break;
      case CatalogOrder.lowestPrice:
        sorted.sort((a, b) => a.price.compareTo(b.price));
      case CatalogOrder.highestPrice:
        sorted.sort((a, b) => b.price.compareTo(a.price));
      case CatalogOrder.bestRated:
        sorted.sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    }
    return sorted;
  }

  @override
  /// Observa os produtos e monta filtros, carregamento, erros, resultados e atualização manual.
  Widget build(BuildContext context) {
    // Ao mudar o termo ou a categoria, a tela passa a observar uma consulta diferente.
    final provider = catalogViewModelProvider((
      search: _search,
      category: _category,
    ));
    final products = ref.watch(provider);
    // A lista de categorias só é necessária na aba Explorar.
    final categories = widget.explore
        ? ref.watch(catalogCategoriesProvider)
        : null;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.explore
                    ? 'Explore por categoria'
                    : 'Catálogo de produtos',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              if (!widget.explore)
                TextField(
                  controller: _searchController,
                  onChanged: _scheduleSearch,
                  // A tecla de pesquisa aplica o termo imediatamente e cancela a espera do temporizador.
                  onSubmitted: (text) {
                    _searchDelay?.cancel();
                    setState(() => _search = text.trim());
                  },
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    labelText: 'Buscar no catálogo',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      tooltip: 'Limpar busca',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _searchDelay?.cancel();
                        _searchController.clear();
                        setState(() => _search = '');
                      },
                    ),
                  ),
                ),
              if (categories != null) ...[
                // Cada resultado do provider tem seu próprio estado de tela.
                categories.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => TextButton.icon(
                    onPressed: () => ref.invalidate(catalogCategoriesProvider),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Recarregar categorias'),
                  ),
                  data: (result) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButton<String>(
                        isExpanded: true,
                        value: result.data.any((item) => item.slug == _category)
                            ? _category!
                            : '',
                        // O valor vazio da opção Todas vira null, que representa ausência de filtro.
                        onChanged: (value) => setState(
                          () => _category = value == '' ? null : value,
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Text('Todas as categorias'),
                          ),
                          for (final category in result.data)
                            DropdownMenuItem(
                              value: category.slug,
                              child: Text(
                                category.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                      ),
                      if (result.fromCache)
                        const Text('Categorias salvas neste dispositivo'),
                    ],
                  ),
                ),
                // A ordenação muda a apresentação da lista carregada.
                DropdownButton<CatalogOrder>(
                  isExpanded: true,
                  value: _order,
                  onChanged: (value) =>
                      setState(() => _order = value ?? CatalogOrder.original),
                  items: [
                    for (final option in CatalogOrder.values)
                      DropdownMenuItem(
                        value: option,
                        child: Text(option.label),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        Expanded(
          // O Riverpod informa se a consulta está carregando, falhou ou retornou dados.
          child: products.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => StatusView(
              icon: Icons.cloud_off_outlined,
              message: readableError(error),
              onRetry: () => ref.invalidate(provider),
            ),
            data: (result) {
              final sorted = _sortProducts(result.data);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          sorted.length == 1
                              ? '1 produto'
                              : '${sorted.length} produtos',
                          style: theme.textTheme.labelLarge,
                        ),
                        TextButton.icon(
                          onPressed: () {
                            ref.invalidate(provider);
                            if (widget.explore) {
                              ref.invalidate(catalogCategoriesProvider);
                            }
                          },
                          icon: const Icon(Icons.refresh, size: 18),
                          label: const Text('Atualizar'),
                        ),
                      ],
                    ),
                  ),
                  // A origem informada pelo repositório controla o aviso de uso do cache.
                  if (result.fromCache) const OfflineNotice(),
                  Expanded(
                    child: sorted.isEmpty
                        ? const StatusView(
                            icon: Icons.search_off,
                            message: 'Nenhum produto encontrado.',
                          )
                        : RefreshIndicator(
                            // O gesto espera uma nova leitura do provider antes de finalizar o indicador.
                            onRefresh: () async {
                              try {
                                ref.invalidate(provider);
                                await ref.read(provider.future);
                              } catch (_) {
                                // O provider exibe o erro na própria página.
                              }
                            },
                            child: _ProductGrid(products: sorted),
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ProductGrid extends StatelessWidget {
  /// Recebe os produtos já filtrados e ordenados para construir seus cards.
  const _ProductGrid({required this.products});

  final List<RemoteProduct> products;

  @override
  /// Adapta a grade à largura e à escala do texto; cada card abre os detalhes do produto.
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textScaler = MediaQuery.textScalerOf(context);
    final dollars = NumberFormat.simpleCurrency(locale: 'pt_BR', name: 'USD');
    return LayoutBuilder(
      builder: (context, constraints) {
        // Texto maior exige mais espaço por card e pode reduzir o número de colunas.
        final minCardWidth = 158 + (textScaler.scale(16) - 16).clamp(0, 96);
        final columns = ((constraints.maxWidth - 28) / minCardWidth)
            .floor()
            .clamp(1, 5);
        return GridView.builder(
          key: const PageStorageKey('catalog-grid'),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const AlwaysScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 146 + textScaler.scale(82),
          ),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final product = products[index];
            return Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => Navigator.pushNamed<void>(
                  context,
                  AppRoutes.productDetails,
                  // Envia o item inteiro para que os detalhes tenham uma prévia durante a consulta.
                  arguments: product,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ProductImage(url: product.thumbnail),
                          Align(
                            alignment: Alignment.topRight,
                            child: FavoriteButton(product: product),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.title,
                            style: theme.textTheme.titleSmall,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            dollars.format(product.price),
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (product.rating case final rating?)
                            Text(
                              '★ ${rating.toStringAsFixed(1)}',
                              style: theme.textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
