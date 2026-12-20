import 'package:medbill_core/medbill_core.dart';
import 'package:test/test.dart';

void main() {
  final clock = DateTime(2026, 12, 20, 17, 0);
  late SampleMedbillRepository repository;

  setUp(() {
    repository = SampleMedbillRepository(now: () => clock);
  });

  test(
    'dashboard totals match today\'s sample bills and collections',
    () async {
      final snapshot = await repository.loadDashboard();

      expect(snapshot.todaySalesCount, 5);
      expect(snapshot.todaySalesTotal, 48670);
      expect(snapshot.todayCollectionsCount, 3);
      expect(snapshot.todayCollectionsTotal, 24820);
      expect(snapshot.salesByDay, hasLength(7));
      expect(snapshot.recentSales, isNotEmpty);
      expect(snapshot.stockAlerts, isNotEmpty);
      expect(snapshot.outstandingTotal, greaterThan(0));
      expect(snapshot.overdueTotal, greaterThan(0));
    },
  );

  test(
    'stock alerts include expired, near expiry, and low stock items',
    () async {
      final alerts = await repository.listStockAlerts();
      final kinds = alerts.map((alert) => alert.kind).toSet();

      expect(kinds, contains(StockAlertKind.expired));
      expect(kinds, contains(StockAlertKind.nearExpiry));
      expect(kinds, contains(StockAlertKind.lowStock));
    },
  );

  test('sample owner auth accepts the documented demo login', () async {
    final session = await SampleOwnerAuth().signIn(
      username: 'Owner',
      password: DemoOwnerCredentials.password,
    );

    expect(session.businessName, DemoOwnerCredentials.businessName);
  });

  test('sample owner auth rejects a wrong password', () async {
    expect(
      () => SampleOwnerAuth().signIn(username: 'owner', password: 'wrong'),
      throwsA(isA<AuthException>()),
    );
  });

  test('formats rupees with Indian grouping', () {
    expect(formatInr(48670), '₹48,670');
    expect(formatInr(1234567), '₹12,34,567');
  });
}
