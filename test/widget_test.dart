import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stocklite/app.dart';

void main() {
  testWidgets('abre a rota inicial do StockLite', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: StockLiteApp()));
    await tester.pumpAndSettle();
    expect(find.text('StockLite'), findsOneWidget);
  });
}
