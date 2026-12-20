import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medbill_billing/app.dart';
import 'package:medbill_core/medbill_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakePinAuth implements PinAuth {
  FakePinAuth({this.acceptPin = '1234'});

  final String acceptPin;

  @override
  Future<SignedInErp> signIn({
    required String serverUrl,
    required String pin,
  }) async {
    if (pin.trim() != acceptPin) {
      throw AuthException('The ERP PIN or session was rejected.');
    }
    return SignedInErp(
      serverUrl: normalizeServerUrl(serverUrl),
      firmName: LiveErpConfig.defaultFirmName,
      displayName: LiveErpConfig.defaultFirmName,
    );
  }

  @override
  Future<void> signOut() async {}
}

class ReadOnlySampleRepository extends SampleMedbillRepository {
  ReadOnlySampleRepository({super.now});

  @override
  bool get supportsErpWrites => false;
}

void main() {
  final clock = DateTime(2026, 12, 20, 17, 0);

  Future<void> pumpApp(
    WidgetTester tester, {
    MedbillRepository? repository,
  }) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MedbillBillingApp(
        auth: FakePinAuth(),
        repository: repository ?? SampleMedbillRepository(now: () => clock),
        now: () => clock,
        initialServerUrl: LiveErpConfig.defaultServerUrl,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> signIn(WidgetTester tester) async {
    expect(find.byKey(const Key('serverUrlField')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('pinField')), '1234');
    await tester.tap(find.byKey(const Key('signInButton')));
    await tester.pumpAndSettle();
  }

  testWidgets('rejects an incorrect ERP PIN', (tester) async {
    await pumpApp(tester);

    await tester.enterText(find.byKey(const Key('pinField')), 'wrong');
    await tester.tap(find.byKey(const Key('signInButton')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('loginError')), findsOneWidget);
    expect(find.text('Bills'), findsNothing);
    expect(find.textContaining('Demo login'), findsNothing);
  });

  testWidgets('signs in and shows sample bills with outstanding amounts', (
    tester,
  ) async {
    await pumpApp(tester);
    await signIn(tester);

    expect(find.text('Bills'), findsWidgets);
    expect(find.text('Hello, RITESH PHARMA'), findsOneWidget);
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

  testWidgets('does not pretend Save Bill was stored on ERP', (tester) async {
    await pumpApp(
      tester,
      repository: ReadOnlySampleRepository(now: () => clock),
    );
    await signIn(tester);

    await tester.tap(find.byKey(const Key('newBillButton')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('saveBillUnavailable')), findsOneWidget);
    final save = tester.widget<FilledButton>(
      find.byKey(const Key('saveBillButton')),
    );
    expect(save.onPressed, isNull);
  });

  testWidgets('does not pretend Payment was stored on ERP', (tester) async {
    await pumpApp(
      tester,
      repository: ReadOnlySampleRepository(now: () => clock),
    );
    await signIn(tester);

    await tester.tap(find.widgetWithText(NavigationDestination, 'Outstanding'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('outstanding-INV-2419')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('paymentSaveUnavailable')),
      240,
    );
    expect(find.byKey(const Key('paymentSaveUnavailable')), findsOneWidget);
    final pay = tester.widget<FilledButton>(
      find.byKey(const Key('recordPaymentButton')),
    );
    expect(pay.onPressed, isNull);
  });
}
