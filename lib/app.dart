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
  const StockLiteApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authViewModelProvider);
    final authenticated = session.asData?.value != null;
    return MaterialApp(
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
      onGenerateRoute: (settings) {
        if (!authenticated) {
          return MaterialPageRoute<void>(builder: (_) => const LoginPage());
        }
        final arguments = settings.arguments;
        if (settings.name == AppRoutes.productDetails &&
            arguments is RemoteProduct) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => ProductDetailsPage(preview: arguments),
          );
        }

        if (settings.name == AppRoutes.inventoryForm &&
            (arguments == null || arguments is LocalProduct)) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) =>
                LocalProductFormPage(product: arguments as LocalProduct?),
          );
        }
        return null;
      },
    );
  }
}

class _HomePage extends ConsumerStatefulWidget {
  const _HomePage();

  @override
  ConsumerState<_HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<_HomePage> {
  int _tab = 0;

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

  void _changeTab(int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tab = index);
  }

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
