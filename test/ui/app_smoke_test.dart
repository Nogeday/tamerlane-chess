import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tamerlane_chess/main.dart';
import 'package:tamerlane_chess/ui/strings_tr.dart';

void main() {
  testWidgets('TamerlaneApp renders app title', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: TamerlaneApp()));
    expect(find.text(StringsTr.appTitle), findsOneWidget);
  });
}
