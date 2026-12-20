import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medbill_billing/app.dart';
import 'package:medbill_core/medbill_core.dart';

void main() {
  final clock = DateTime(2026, 12, 20, 17, 0);

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MedbillBillingApp(
        auth: SampleBillingAuth(),
        repository: SampleMedbillRepository(now: () => clock),
        now: () => clock,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> signIn(WidgetTester tester) async {
    await tester.enterText(find.byKey(const Key('usernameField')), 'billing');
    await tester.enterText(
      find.byKey(const Key('passwordField')),
      DemoBillingCredentials.password,
    );
    await tester.tap(find.byKey(const Key('signInButton')));
    await tester.pumpAndSettle();
  }

  testWidgets('rejects an incorrect billing password', (tester) async {
    await pumpApp(tester);

    await tester.enterText(find.byKey(const Key('usernameField')), 'billing');
    await tester.enterText(find.byKey(const Key('passwordField')), 'wrong');
    await tester.tap(find.byKey(const Key('signInButton')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('loginError')), findsOneWidget);
    expect(find.text('Bills'), findsNothing);
  });

  testWidgets('rejects the owner demo login', (tester) async {
    await pumpApp(tester);

    await tester.enterText(find.byKey(const Key('usernameField')), 'owner');
    await tester.enterText(
      find.byKey(const Key('passwordField')),
      DemoOwnerCredentials.password,
    );
    await tester.tap(find.byKey(const Key('signInButton')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('loginError')), findsOneWidget);
  });

  testWidgets('signs in and shows sample bills with outstanding amounts', (
    tester,
  ) async {
    await pumpApp(tester);
    await signIn(tester);

    expect(find.text('Bills'), findsWidgets);
    expect(find.text('Hello, Billing Desk'), findsOneWidget);
    expect(find.text('₹48,670'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('INV-2420 · 18 items'), 240);
    expect(find.text('Green Leaf Medicals'), findsWidgets);
    expect(find.text('Due ₹15,220'), findsOneWidget);

    await tester.tap(find.widgetWithText(NavigationDestination, 'Outstanding'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('outstandingTotal')), findsOneWidget);
    expect(find.text('₹48,920'), findsOneWidget);
    expect(find.byKey(const Key('outstanding-INV-2419')), findsOneWidget);
  });

  testWidgets('creates a bill and records a payment against it', (
    tester,
  ) async {
    await pumpApp(tester);
    await signIn(tester);

    await tester.tap(find.byKey(const Key('newBillButton')));
    await tester.pumpAndSettle();
    expect(find.text('New bill'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('customerField')),
      'City Care Pharmacy',
    );
    await tester.enterText(find.byKey(const Key('lineQty-0')), '2');
    await tester.enterText(find.byKey(const Key('lineRate-0')), '100');
    await tester.enterText(find.byKey(const Key('lineGst-0')), '12');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('draftBillTotal')), findsOneWidget);
    expect(find.text('₹224.00'), findsWidgets);

    await tester.tap(find.byKey(const Key('saveBillButton')));
    await tester.pumpAndSettle();
    expect(find.text('INV-2423'), findsOneWidget);
    expect(find.byKey(const Key('billOutstanding')), findsOneWidget);
    expect(find.text('₹224.00'), findsWidgets);

    await tester.tap(find.byKey(const Key('recordPaymentButton')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('paymentAmountField')), '100');
    await tester.tap(find.byKey(const Key('savePaymentButton')));
    await tester.pumpAndSettle();

    expect(find.text('Partial'), findsOneWidget);
    expect(find.text('₹124.00'), findsWidgets);
    expect(find.text('₹100'), findsOneWidget);
  });
}
