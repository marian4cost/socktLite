import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme/app_theme.dart';

class StockLiteApp extends StatelessWidget {
  const StockLiteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StockLite',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('pt', 'BR')],
      routes: {
        '/': (_) => Scaffold(
          appBar: AppBar(title: const Text('StockLite')),
          body: const Center(child: Text('Estrutura inicial do StockLite')),
        ),
      },
    );
  }
}
