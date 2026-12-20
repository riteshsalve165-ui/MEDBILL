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

  test('suggested order quantity uses sales and reorder level', () {
    expect(
      suggestedOrderQuantity(
        quantityOnHand: 18,
        reorderLevel: 40,
        soldLast7Days: 39,
      ),
      61,
    );
    expect(
      suggestedOrderQuantity(
        quantityOnHand: 120,
        reorderLevel: 50,
        soldLast7Days: 39,
      ),
      0,
    );
  });

  test('auto suggestions show sold quantity and suggested order', () async {
    final suggestions = await repository.suggestPurchaseOrder();
    final paracetamol = suggestions.firstWhere(
      (item) => item.item.sku == 'PCM-650',
    );

    expect(paracetamol.soldLast7Days, 39);
    expect(paracetamol.suggestedQuantity, 61);
    expect(suggestions.any((item) => item.item.sku == 'ORS-21'), isFalse);
  });

  test('shortage report includes short and below-reorder items', () async {
    final shortages = await repository.shortageReport();
    final kinds = shortages.map((item) => item.kind).toSet();

    expect(kinds, contains(ShortageKind.short));
    expect(kinds, contains(ShortageKind.belowReorder));
    expect(shortages.any((item) => item.item.sku == 'CF-100'), isTrue);
    expect(shortages.any((item) => item.item.sku == 'PCM-650'), isTrue);
  });

  test('sudden sales flags items whose sales jumped today', () async {
    final sudden = await repository.suddenSales();

    expect(sudden, isNotEmpty);
    expect(sudden.any((item) => item.item.sku == 'AZI-500'), isTrue);
    expect(isSuddenSale(todayQuantity: 11, previousDailyAverage: 1.5), isTrue);
    expect(isSuddenSale(todayQuantity: 2, previousDailyAverage: 1), isFalse);
  });

  test('creates auto and manual purchase orders in memory', () async {
    final autoOrder = await repository.createAutoPurchaseOrder(
      supplierName: 'Apex Pharma Supply',
    );
    expect(autoOrder.source, PurchaseOrderSource.auto);
    expect(autoOrder.lines, isNotEmpty);
    expect(
      autoOrder.lines.any(
        (line) => line.sku == 'PCM-650' && line.quantity == 61,
      ),
      isTrue,
    );

    final manual = await repository.createPurchaseOrder(
      supplierName: 'MediSource Distributors',
      lines: const [PurchaseOrderDraftLine(sku: 'ORS-21', quantity: 12)],
    );
    expect(manual.source, PurchaseOrderSource.manual);
    expect(manual.lines.single.quantity, 12);

    final orders = await repository.listPurchaseOrders();
    expect(orders, hasLength(2));
  });
}
