import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:unitransit_app/main.dart';
import 'package:unitransit_app/providers/app_state.dart';

void main() {
  testWidgets('UniTransit renders LoginScreen when logged out',
      (WidgetTester tester) async {
    final appState = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: appState,
        child: const UniTransitApp(),
      ),
    );
    expect(find.text('UniTransit'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
  });
}
