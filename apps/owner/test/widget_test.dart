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

    await tester.enterText(find.byKey(const Key('usernameField')), 'owner');
    await tester.enterText(
      find.byKey(const Key('passwordField')),
      DemoOwnerCredentials.password,
    );
    await tester.tap(find.byKey(const Key('signInButton')));
    await tester.pumpAndSettle();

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
}
