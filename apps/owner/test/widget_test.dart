import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medbill_core/medbill_core.dart';
import 'package:medbill_owner/app.dart';

void main() {
  final clock = DateTime(2026, 12, 20, 17, 0);

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MedbillOwnerApp(
        auth: SampleOwnerAuth(),
        repository: SampleMedbillRepository(now: () => clock),
        now: () => clock,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> signIn(WidgetTester tester) async {
    await tester.enterText(find.byKey(const Key('usernameField')), 'owner');
    await tester.enterText(
      find.byKey(const Key('passwordField')),
      DemoOwnerCredentials.password,
    );
    await tester.tap(find.byKey(const Key('signInButton')));
    await tester.pumpAndSettle();
  }

  testWidgets('rejects an incorrect owner password', (tester) async {
    await pumpApp(tester);

    await tester.enterText(find.byKey(const Key('usernameField')), 'owner');
    await tester.enterText(find.byKey(const Key('passwordField')), 'wrong');
    await tester.tap(find.byKey(const Key('signInButton')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('loginError')), findsOneWidget);
    expect(find.text('Owner dashboard'), findsNothing);
  });

  testWidgets('signs in and shows today\'s dashboard figures', (tester) async {
    await pumpApp(tester);
    await signIn(tester);

    expect(find.text('Owner dashboard'), findsOneWidget);
    expect(find.text('MedBill Distributors'), findsOneWidget);
    expect(find.text("Today's sales"), findsOneWidget);
    expect(find.text('₹48,670'), findsOneWidget);
    expect(find.text('Collections'), findsWidgets);
    expect(find.text('Receivables'), findsOneWidget);
    expect(find.text('Stock alerts'), findsWidgets);
    expect(find.text('Sales, last 7 days'), findsOneWidget);
    final todayBar = tester.getSize(
      find.byKey(const Key('salesBar-2026-12-20')),
    );
    expect(todayBar.height, greaterThan(8));
    expect(todayBar.width, greaterThan(8));

    await tester.tap(find.text('Sales'));
    await tester.pumpAndSettle();
    expect(find.text('Recent bills'), findsOneWidget);

    await tester.tap(find.text('Stock'));
    await tester.pumpAndSettle();
    expect(find.textContaining('alerts'), findsWidgets);

    await tester.tap(find.text('Accounts'));
    await tester.pumpAndSettle();
    expect(find.text('Outstanding receivables'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Collections'), 240);
    expect(find.text('Collections'), findsOneWidget);
  });

  testWidgets('creates auto and manual purchase orders from Orders', (
    tester,
  ) async {
    await pumpApp(tester);
    await signIn(tester);

    await tester.tap(find.text('Orders'));
    await tester.pumpAndSettle();

    expect(find.text('Shortage report'), findsOneWidget);
    expect(find.text('Cough syrup 100 ml'), findsWidgets);
    await tester.scrollUntilVisible(find.text('Sudden sales'), 240);
    expect(find.text('Sudden sales'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Azithromycin 500 mg'), 240);
    expect(find.text('Azithromycin 500 mg'), findsWidgets);
    await tester.scrollUntilVisible(find.text('Suggested purchase order'), 240);
    expect(find.text('Suggested purchase order'), findsOneWidget);
    expect(find.textContaining('Sold 39 strips in 7 days'), findsOneWidget);
    expect(find.text('Order 61'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('createAutoPoButton')),
      240,
    );
    await tester.tap(find.byKey(const Key('createAutoPoButton')));
    await tester.pumpAndSettle();
    expect(find.text('PO-1001'), findsOneWidget);
    expect(find.text('Paracetamol 650 mg'), findsWidgets);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('PO-1001'), 240);
    expect(find.text('PO-1001'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('createManualPoButton')),
      -240,
    );
    await tester.tap(find.byKey(const Key('createManualPoButton')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('increase-ORS-21')),
      240,
    );
    await tester.tap(find.byKey(const Key('increase-ORS-21')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('saveManualPoButton')),
      240,
    );
    await tester.tap(find.byKey(const Key('saveManualPoButton')));
    await tester.pumpAndSettle();
    expect(find.text('PO-1002'), findsOneWidget);
    expect(find.text('ORS sachets'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('PO-1002'), 240);
    expect(find.text('PO-1002'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('PO-1001'), 240);
    expect(find.text('PO-1001'), findsOneWidget);
  });
}
