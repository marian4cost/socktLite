// Configuro o tema, o idioma e as abas. Aqui também recebo o produto escolhido
// e abro a tela de detalhes ou o formulário do estoque.

// No roteiro — Ao tocar num resultado de phone, esta configuração abre os
// detalhes. No Estoque, ela abre o formulário vazio ou com o Caderno
// preenchido.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/navigation/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/auth_viewmodel.dart';
import 'features/auth/presentation/login_page.dart';
import 'features/catalog/domain/remote_product.dart';
import 'features/catalog/presentation/catalog_page.dart';
import 'features/catalog/presentation/product_details_page.dart';
import 'features/catalog/presentation/remote_product_form_page.dart';
import 'features/favorites/presentation/favorites_page.dart';
import 'features/inventory/domain/local_product.dart';
import 'features/inventory/presentation/inventory_page.dart';
import 'features/inventory/presentation/local_product_form_page.dart';

class StockLiteApp extends ConsumerWidget {
  // Widget raiz do tema, da localização e da navegação.
  const StockLiteApp({super.key});

  // Mantém as rotas tipadas originais e verifica a sessão, integrada na etapa 4.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authViewModelProvider);
    final authenticated = session.asData?.value != null;
    return MaterialApp(
      // A integração de sessão da etapa 4 recria a navegação ao entrar ou sair.
      key: ValueKey(authenticated),
      title: 'StockLite',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('pt', 'BR')],
      routes: {
        AppRoutes.home: (_) =>
            authenticated ? const _HomePage() : const LoginPage(),
      },
      // A rota recebe o produto do catálogo ou o item opcional do estoque.
      onGenerateRoute: (settings) {
        if (!authenticated) {
          return MaterialPageRoute<void>(builder: (_) => const LoginPage());
        }
        // A tela anterior passa o objeto, e a rota confere tanto o nome quanto o tipo.
        final arguments = settings.arguments;
        if (settings.name == AppRoutes.productDetails &&
            arguments is RemoteProduct) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => ProductDetailsPage(preview: arguments),
          );
        }

        // O formulário abre vazio com null e vem preenchido se receber um LocalProduct.
        if (settings.name == AppRoutes.inventoryForm &&
            (arguments == null || arguments is LocalProduct)) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) =>
                LocalProductFormPage(product: arguments as LocalProduct?),
          );
        }
        // Devolve a decisão ao Navigator quando esta função não reconhece a rota.
        return null;
      },
    );
  }
}

class _HomePage extends ConsumerStatefulWidget {
  // Página que reúne os destinos da navegação principal.
  const _HomePage();

  // Mantém a aba ativa no estado da página inicial.
  @override
  ConsumerState<_HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<_HomePage> {
  int _tab = 0;

  // A ordem dos destinos acompanha a ordem dos filhos da pilha de telas.
  static const _destinations = [
    NavigationDestination(
      icon: Icon(Icons.grid_view_outlined),
      selectedIcon: Icon(Icons.grid_view_rounded),
      label: 'Catálogo',
    ),
    NavigationDestination(
      icon: Icon(Icons.explore_outlined),
      selectedIcon: Icon(Icons.explore),
      label: 'Explorar',
    ),
    NavigationDestination(
      icon: Icon(Icons.inventory_2_outlined),
      selectedIcon: Icon(Icons.inventory_2),
      label: 'Estoque',
    ),
    NavigationDestination(
      icon: Icon(Icons.favorite_border),
      selectedIcon: Icon(Icons.favorite),
      label: 'Favoritos',
    ),
  ];

  // Fecha o teclado antes de trocar a aba.
  void _changeTab(int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tab = index);
  }

  // Usa navegação lateral em janelas largas e inferior nas compactas.
  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 760;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Sair',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authViewModelProvider.notifier).logout(),
          ),
        ],
        title: Row(
          children: [
            Icon(Icons.inventory_2_outlined, color: colors.primary),
            const SizedBox(width: 10),
            const Text(
              'StockLite',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
      body: SafeArea(
        bottom: wide,
        child: Row(
          children: [
            if (wide)
              NavigationRail(
                selectedIndex: _tab,
                labelType: NavigationRailLabelType.all,
                onDestinationSelected: _changeTab,
                destinations: [
                  for (final destination in _destinations)
                    NavigationRailDestination(
                      icon: destination.icon,
                      selectedIcon: destination.selectedIcon,
                      label: Text(destination.label),
                    ),
                ],
              ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  // Mantém as buscas e filtros ao alternar as abas.
                  child: IndexedStack(
                    index: _tab,
                    sizing: StackFit.expand,
                    children: const [
                      CatalogPage(key: PageStorageKey('catalog')),
                      CatalogPage(
                        key: PageStorageKey('explore'),
                        explore: true,
                      ),
                      InventoryPage(),
                      FavoritesPage(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              destinations: _destinations,
              selectedIndex: _tab,
              onDestinationSelected: _changeTab,
            ),
      // A aba Estoque abre o formulário sem argumentos para criar um item.
      floatingActionButton: _tab == 2
          ? FloatingActionButton.extended(
              onPressed: () =>
                  Navigator.pushNamed<void>(context, AppRoutes.inventoryForm),
              icon: const Icon(Icons.add),
              label: const Text('Novo produto'),
            )
          : _tab == 0
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const RemoteProductFormPage(),
                ),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Novo produto'),
            )
          : null,
    );
  }
}
