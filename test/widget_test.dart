import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nac_virtual_accompanist/app.dart';

void main() {
  testWidgets('App launches and shows title', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: NacAccompanistApp()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Virtual Accompanist'), findsOneWidget);
    expect(find.text('New Service'), findsOneWidget);
    expect(find.text('Browse Hymns'), findsOneWidget);
  });
}
