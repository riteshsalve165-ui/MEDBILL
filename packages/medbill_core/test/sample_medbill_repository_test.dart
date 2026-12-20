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

  test('sample billing auth is separate from the owner login', () async {
    final session = await SampleBillingAuth().signIn(
      username: 'Billing',
      password: DemoBillingCredentials.password,
    );
    expect(session.displayName, DemoBillingCredentials.displayName);

    expect(
      () => SampleBillingAuth().signIn(
        username: DemoOwnerCredentials.username,
        password: DemoOwnerCredentials.password,
      ),
      throwsA(isA<AuthException>()),
    );
  });

  test('formats rupees with Indian grouping', () {
    expect(formatInr(48670), '₹48,670');
    expect(formatInr(1234567), '₹12,34,567');
  });

  test('line GST totals add quantity, rate, and tax', () {
    final amounts = computeLineAmounts(quantity: 2, rate: 100, gstPercent: 12);
    expect(amounts.taxableAmount, 200);
    expect(amounts.gstAmount, 24);
    expect(amounts.lineTotal, 224);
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

  test(
    'sample bills keep Owner invoice totals and outstanding amounts',
    () async {
      final bills = await repository.listBills();
      final sales = await repository.listSales();
      final receivables = await repository.listReceivables();

      expect(bills, hasLength(sales.length));
      expect(
        bills.map((bill) => bill.invoiceNumber).toSet(),
        sales.map((sale) => sale.invoiceNumber).toSet(),
      );

      final greenLeaf = bills.firstWhere(
        (bill) => bill.invoiceNumber == 'INV-2420',
      );
      expect(greenLeaf.grandTotal, 15220);
      expect(greenLeaf.outstandingAmount, 15220);
      expect(greenLeaf.status, SaleStatus.unpaid);
      expect(greenLeaf.lines, isNotEmpty);
      expect(greenLeaf.gstTotal, greaterThan(0));

      final sunrise = bills.firstWhere(
        (bill) => bill.invoiceNumber == 'INV-2419',
      );
      expect(sunrise.grandTotal, 8650);
      expect(sunrise.paidAmount, 5000);
      expect(sunrise.outstandingAmount, 3650);
      expect(sunrise.status, SaleStatus.partial);

      expect(receivables.map((item) => item.invoiceNumber).toSet(), {
        'INV-2420',
        'INV-2422',
        'INV-2419',
        'INV-2403',
        'INV-2411',
        'INV-2388',
      });
      expect(
        receivables.fold<double>(0, (sum, item) => sum + item.amountDue),
        48920,
      );
    },
  );

  test('creating a bill and recording payment updates outstanding', () async {
    final created = await repository.createBill(
      customerName: 'City Care Pharmacy',
      lines: const [
        BillDraftLine(sku: 'ORS-21', quantity: 2, rate: 100, gstPercent: 12),
      ],
    );

    expect(created.invoiceNumber, 'INV-2423');
    expect(created.taxableTotal, 200);
    expect(created.gstTotal, 24);
    expect(created.grandTotal, 224);
    expect(created.outstandingAmount, 224);
    expect(created.status, SaleStatus.unpaid);

    final sales = await repository.listSales();
    expect(sales.first.invoiceNumber, 'INV-2423');
    expect((await repository.loadDashboard()).todaySalesCount, 6);

    final partial = await repository.recordPayment(
      billId: created.id,
      amount: 100,
      method: CollectionMethod.upi,
      reference: 'UPI-90001',
    );
    expect(partial.status, SaleStatus.partial);
    expect(partial.outstandingAmount, 124);

    final paid = await repository.recordPayment(
      billId: created.id,
      amount: 124,
      method: CollectionMethod.cash,
    );
    expect(paid.status, SaleStatus.paid);
    expect(paid.outstandingAmount, 0);

    final payments = await repository.listBillPayments(created.id);
    expect(payments, hasLength(2));
    expect(
      (await repository.listReceivables()).any(
        (item) => item.invoiceNumber == 'INV-2423',
      ),
      isFalse,
    );
    expect(
      (await repository.listCollections()).any(
        (item) => item.invoiceNumber == 'INV-2423' && item.amount == 100,
      ),
      isTrue,
    );
  });

  test('rejects a payment larger than the outstanding amount', () async {
    expect(
      () => repository.recordPayment(
        billId: 's-103',
        amount: 20000,
        method: CollectionMethod.cash,
      ),
      throwsA(isA<ArgumentError>()),
    );
  });
}
