import '../format/dates.dart';
import '../models/collection.dart';
import '../models/dashboard_snapshot.dart';
import '../models/purchase_order.dart';
import '../models/receivable.dart';
import '../models/sale.dart';
import '../models/stock_item.dart';
import '../purchasing/purchasing_math.dart';
import 'medbill_repository.dart';

/// In-memory sample data for the first Owner app version.
///
/// There is no MedBill backend yet. Dates are generated relative to [now] so
/// the dashboard always shows a current trading day. Replace this class with a
/// network repository when the shared backend is ready; keep [MedbillRepository]
/// as the app-facing contract.
class SampleMedbillRepository implements MedbillRepository {
  SampleMedbillRepository({DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  final List<PurchaseOrder> _purchaseOrders = [];
  int _poSequence = 1001;

  static const suppliers = <String>[
    'Apex Pharma Supply',
    'MediSource Distributors',
  ];

  DateTime get _today {
    final value = _now();
    return DateTime(value.year, value.month, value.day);
  }

  DateTime _at(int daysAgo, int hour, int minute) {
    return _today
        .subtract(Duration(days: daysAgo))
        .add(Duration(hours: hour, minutes: minute));
  }

  SaleLine _line(String sku, int quantity) {
    final item = _stock.firstWhere((stock) => stock.sku == sku);
    return SaleLine(
      sku: item.sku,
      productName: item.productName,
      quantity: quantity,
      unit: item.unit,
    );
  }

  Sale _sale({
    required String id,
    required String invoiceNumber,
    required String customerName,
    required DateTime billedAt,
    required double amount,
    required SaleStatus status,
    required List<SaleLine> lines,
  }) {
    return Sale(
      id: id,
      invoiceNumber: invoiceNumber,
      customerName: customerName,
      billedAt: billedAt,
      amount: amount,
      itemCount: lines.fold<int>(0, (sum, line) => sum + line.quantity),
      status: status,
      lines: lines,
    );
  }

  List<Sale> get _sales => [
    _sale(
      id: 's-101',
      invoiceNumber: 'INV-2418',
      customerName: 'City Care Pharmacy',
      billedAt: _at(0, 9, 15),
      amount: 12480,
      status: SaleStatus.paid,
      lines: [_line('PCM-650', 8), _line('AMX-500', 4), _line('ORS-21', 2)],
    ),
    _sale(
      id: 's-102',
      invoiceNumber: 'INV-2419',
      customerName: 'Sunrise Clinic',
      billedAt: _at(0, 10, 40),
      amount: 8650,
      status: SaleStatus.partial,
      lines: [_line('AZI-500', 6), _line('CTZ-10', 3)],
    ),
    _sale(
      id: 's-103',
      invoiceNumber: 'INV-2420',
      customerName: 'Green Leaf Medicals',
      billedAt: _at(0, 12, 5),
      amount: 15220,
      status: SaleStatus.unpaid,
      lines: [
        _line('PCM-650', 6),
        _line('VTD-60', 4),
        _line('INS-GLR', 2),
        _line('GLV-M', 6),
      ],
    ),
    _sale(
      id: 's-104',
      invoiceNumber: 'INV-2421',
      customerName: 'Hope Hospital Stores',
      billedAt: _at(0, 14, 20),
      amount: 7340,
      status: SaleStatus.paid,
      lines: [_line('AMX-500', 3), _line('ORS-21', 4)],
    ),
    _sale(
      id: 's-105',
      invoiceNumber: 'INV-2422',
      customerName: 'Wellness Point Chemist',
      billedAt: _at(0, 16, 10),
      amount: 4980,
      status: SaleStatus.unpaid,
      lines: [_line('AZI-500', 5), _line('PCM-650', 1), _line('CF-100', 4)],
    ),
    _sale(
      id: 's-091',
      invoiceNumber: 'INV-2410',
      customerName: 'City Care Pharmacy',
      billedAt: _at(1, 11, 0),
      amount: 11040,
      status: SaleStatus.paid,
      lines: [_line('PCM-650', 4), _line('AMX-500', 3), _line('ORS-21', 5)],
    ),
    _sale(
      id: 's-092',
      invoiceNumber: 'INV-2411',
      customerName: 'Northside Pharmacy',
      billedAt: _at(1, 15, 30),
      amount: 6780,
      status: SaleStatus.partial,
      lines: [_line('CTZ-10', 2), _line('VTD-60', 2), _line('GLV-M', 4)],
    ),
    _sale(
      id: 's-093',
      invoiceNumber: 'INV-2412',
      customerName: 'Sunrise Clinic',
      billedAt: _at(1, 17, 45),
      amount: 9320,
      status: SaleStatus.paid,
      lines: [
        _line('AZI-500', 2),
        _line('INS-GLR', 1),
        _line('PCM-650', 3),
        _line('ORS-21', 4),
      ],
    ),
    _sale(
      id: 's-081',
      invoiceNumber: 'INV-2402',
      customerName: 'Green Leaf Medicals',
      billedAt: _at(2, 10, 20),
      amount: 14110,
      status: SaleStatus.paid,
      lines: [_line('PCM-650', 5), _line('AMX-500', 4), _line('ORS-21', 7)],
    ),
    _sale(
      id: 's-082',
      invoiceNumber: 'INV-2403',
      customerName: 'Hope Hospital Stores',
      billedAt: _at(2, 13, 50),
      amount: 18840,
      status: SaleStatus.unpaid,
      lines: [
        _line('AZI-500', 3),
        _line('VTD-60', 3),
        _line('INS-GLR', 2),
        _line('GLV-M', 5),
        _line('CTZ-10', 4),
        _line('AMX-500', 4),
        _line('CF-100', 2),
      ],
    ),
    _sale(
      id: 's-071',
      invoiceNumber: 'INV-2394',
      customerName: 'Wellness Point Chemist',
      billedAt: _at(3, 9, 40),
      amount: 7560,
      status: SaleStatus.paid,
      lines: [_line('PCM-650', 3), _line('ORS-21', 5)],
    ),
    _sale(
      id: 's-072',
      invoiceNumber: 'INV-2395',
      customerName: 'City Care Pharmacy',
      billedAt: _at(3, 16, 5),
      amount: 10290,
      status: SaleStatus.paid,
      lines: [
        _line('AMX-500', 4),
        _line('AZI-500', 2),
        _line('VTD-60', 2),
        _line('GLV-M', 3),
      ],
    ),
    _sale(
      id: 's-061',
      invoiceNumber: 'INV-2388',
      customerName: 'Northside Pharmacy',
      billedAt: _at(4, 12, 15),
      amount: 8450,
      status: SaleStatus.partial,
      lines: [_line('PCM-650', 3), _line('CTZ-10', 2), _line('ORS-21', 4)],
    ),
    _sale(
      id: 's-051',
      invoiceNumber: 'INV-2380',
      customerName: 'Sunrise Clinic',
      billedAt: _at(5, 11, 25),
      amount: 12670,
      status: SaleStatus.paid,
      lines: [
        _line('AMX-500', 5),
        _line('AZI-500', 2),
        _line('VTD-60', 3),
        _line('INS-GLR', 1),
        _line('GLV-M', 2),
      ],
    ),
    _sale(
      id: 's-041',
      invoiceNumber: 'INV-2372',
      customerName: 'Hope Hospital Stores',
      billedAt: _at(6, 14, 0),
      amount: 16320,
      status: SaleStatus.paid,
      lines: [
        _line('PCM-650', 6),
        _line('ORS-21', 8),
        _line('AMX-500', 3),
        _line('CTZ-10', 2),
        _line('CF-100', 2),
      ],
    ),
  ];

  List<StockItem> get _stock => [
    StockItem(
      sku: 'PCM-650',
      productName: 'Paracetamol 650 mg',
      batchNumber: 'PC2409A',
      quantity: 18,
      reorderLevel: 40,
      unit: 'strips',
      expiresOn: _today.add(const Duration(days: 280)),
    ),
    StockItem(
      sku: 'AMX-500',
      productName: 'Amoxicillin 500 mg',
      batchNumber: 'AX2411C',
      quantity: 26,
      reorderLevel: 30,
      unit: 'strips',
      expiresOn: _today.add(const Duration(days: 18)),
    ),
    StockItem(
      sku: 'ORS-21',
      productName: 'ORS sachets',
      batchNumber: 'OR2408B',
      quantity: 120,
      reorderLevel: 50,
      unit: 'sachets',
      expiresOn: _today.add(const Duration(days: 140)),
    ),
    StockItem(
      sku: 'CTZ-10',
      productName: 'Cetirizine 10 mg',
      batchNumber: 'CZ2312D',
      quantity: 9,
      reorderLevel: 24,
      unit: 'strips',
      expiresOn: _today.subtract(const Duration(days: 4)),
    ),
    StockItem(
      sku: 'AZI-500',
      productName: 'Azithromycin 500 mg',
      batchNumber: 'AZ2410E',
      quantity: 42,
      reorderLevel: 20,
      unit: 'strips',
      expiresOn: _today.add(const Duration(days: 32)),
    ),
    StockItem(
      sku: 'INS-GLR',
      productName: 'Insulin Glargine',
      batchNumber: 'IG2412F',
      quantity: 6,
      reorderLevel: 12,
      unit: 'pens',
      expiresOn: _today.add(const Duration(days: 90)),
    ),
    StockItem(
      sku: 'GLV-M',
      productName: 'Surgical gloves, medium',
      batchNumber: 'GV2407G',
      quantity: 34,
      reorderLevel: 15,
      unit: 'boxes',
      expiresOn: _today.add(const Duration(days: 400)),
    ),
    StockItem(
      sku: 'VTD-60',
      productName: 'Vitamin D3 60,000 IU',
      batchNumber: 'VD2411H',
      quantity: 11,
      reorderLevel: 20,
      unit: 'strips',
      expiresOn: _today.add(const Duration(days: 210)),
    ),
    StockItem(
      sku: 'CF-100',
      productName: 'Cough syrup 100 ml',
      batchNumber: 'CF2410J',
      quantity: 0,
      reorderLevel: 16,
      unit: 'bottles',
      expiresOn: _today.add(const Duration(days: 160)),
    ),
  ];

  List<Receivable> get _receivables => [
    Receivable(
      id: 'r-01',
      customerName: 'Green Leaf Medicals',
      invoiceNumber: 'INV-2420',
      amountDue: 15220,
      dueDate: _today.add(const Duration(days: 6)),
    ),
    Receivable(
      id: 'r-02',
      customerName: 'Wellness Point Chemist',
      invoiceNumber: 'INV-2422',
      amountDue: 4980,
      dueDate: _today.add(const Duration(days: 4)),
    ),
    Receivable(
      id: 'r-03',
      customerName: 'Sunrise Clinic',
      invoiceNumber: 'INV-2419',
      amountDue: 3650,
      dueDate: _today.subtract(const Duration(days: 1)),
    ),
    Receivable(
      id: 'r-04',
      customerName: 'Hope Hospital Stores',
      invoiceNumber: 'INV-2403',
      amountDue: 18840,
      dueDate: _today.subtract(const Duration(days: 3)),
    ),
    Receivable(
      id: 'r-05',
      customerName: 'Northside Pharmacy',
      invoiceNumber: 'INV-2411',
      amountDue: 2780,
      dueDate: _today.subtract(const Duration(days: 8)),
    ),
    Receivable(
      id: 'r-06',
      customerName: 'Northside Pharmacy',
      invoiceNumber: 'INV-2388',
      amountDue: 3450,
      dueDate: _today.subtract(const Duration(days: 12)),
    ),
  ];

  List<Collection> get _collections => [
    Collection(
      id: 'c-31',
      customerName: 'City Care Pharmacy',
      amount: 12480,
      collectedAt: _at(0, 9, 40),
      method: CollectionMethod.upi,
      reference: 'UPI-88421',
    ),
    Collection(
      id: 'c-32',
      customerName: 'Hope Hospital Stores',
      amount: 7340,
      collectedAt: _at(0, 14, 35),
      method: CollectionMethod.bankTransfer,
      reference: 'NEFT-19022',
    ),
    Collection(
      id: 'c-33',
      customerName: 'Sunrise Clinic',
      amount: 5000,
      collectedAt: _at(0, 11, 10),
      method: CollectionMethod.cash,
    ),
    Collection(
      id: 'c-21',
      customerName: 'City Care Pharmacy',
      amount: 11040,
      collectedAt: _at(1, 12, 5),
      method: CollectionMethod.upi,
      reference: 'UPI-88310',
    ),
    Collection(
      id: 'c-22',
      customerName: 'Sunrise Clinic',
      amount: 9320,
      collectedAt: _at(1, 18, 0),
      method: CollectionMethod.cheque,
      reference: 'CHQ-4419',
    ),
    Collection(
      id: 'c-11',
      customerName: 'Green Leaf Medicals',
      amount: 14110,
      collectedAt: _at(2, 16, 20),
      method: CollectionMethod.bankTransfer,
      reference: 'NEFT-18940',
    ),
    Collection(
      id: 'c-01',
      customerName: 'Wellness Point Chemist',
      amount: 7560,
      collectedAt: _at(3, 10, 15),
      method: CollectionMethod.cash,
    ),
  ];

  List<StockAlert> _alertsFor(DateTime day) {
    final alerts = <StockAlert>[];
    for (final item in _stock) {
      if (item.isExpiredOn(day)) {
        alerts.add(StockAlert(item: item, kind: StockAlertKind.expired));
      } else if (item.isNearExpiryOn(day)) {
        alerts.add(StockAlert(item: item, kind: StockAlertKind.nearExpiry));
      }
      if (item.isLowStock) {
        alerts.add(StockAlert(item: item, kind: StockAlertKind.lowStock));
      }
    }
    alerts.sort((a, b) {
      final rank = {
        StockAlertKind.expired: 0,
        StockAlertKind.nearExpiry: 1,
        StockAlertKind.lowStock: 2,
      };
      return rank[a.kind]!.compareTo(rank[b.kind]!);
    });
    return alerts;
  }

  int _soldOn(String sku, DateTime day) {
    var total = 0;
    for (final sale in _sales) {
      if (!isSameDay(sale.billedAt, day)) {
        continue;
      }
      for (final line in sale.lines) {
        if (line.sku == sku) {
          total += line.quantity;
        }
      }
    }
    return total;
  }

  int _soldLast7Days(String sku) {
    var total = 0;
    for (var daysAgo = 0; daysAgo < 7; daysAgo++) {
      total += _soldOn(sku, _today.subtract(Duration(days: daysAgo)));
    }
    return total;
  }

  double _previousDailyAverage(String sku) {
    var total = 0;
    for (var daysAgo = 1; daysAgo <= 6; daysAgo++) {
      total += _soldOn(sku, _today.subtract(Duration(days: daysAgo)));
    }
    return total / 6;
  }

  PurchaseOrder _storeOrder({
    required String supplierName,
    required PurchaseOrderSource source,
    required List<PurchaseOrderLine> lines,
  }) {
    if (supplierName.trim().isEmpty) {
      throw ArgumentError('Choose a supplier.');
    }
    if (lines.isEmpty) {
      throw ArgumentError('Add at least one item to the purchase order.');
    }
    final order = PurchaseOrder(
      id: 'po-$_poSequence',
      poNumber: 'PO-$_poSequence',
      supplierName: supplierName.trim(),
      createdAt: _now(),
      source: source,
      status: PurchaseOrderStatus.submitted,
      lines: lines,
    );
    _poSequence += 1;
    _purchaseOrders.insert(0, order);
    return order;
  }

  @override
  Future<DashboardSnapshot> loadDashboard() async {
    final now = _now();
    final todaySales = _sales.where((sale) => isSameDay(sale.billedAt, now));
    final todayCollections = _collections.where(
      (item) => isSameDay(item.collectedAt, now),
    );
    final recentSales = [..._sales]
      ..sort((a, b) => b.billedAt.compareTo(a.billedAt));
    final recentCollections = [..._collections]
      ..sort((a, b) => b.collectedAt.compareTo(a.collectedAt));
    final receivables = [..._receivables]
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    final salesByDay = <DailySalesTotal>[];
    for (var daysAgo = 6; daysAgo >= 0; daysAgo--) {
      final day = _today.subtract(Duration(days: daysAgo));
      final amount = _sales
          .where((sale) => isSameDay(sale.billedAt, day))
          .fold<double>(0, (sum, sale) => sum + sale.amount);
      salesByDay.add(DailySalesTotal(day: day, amount: amount));
    }

    return DashboardSnapshot(
      asOf: now,
      todaySalesTotal: todaySales.fold<double>(
        0,
        (sum, sale) => sum + sale.amount,
      ),
      todaySalesCount: todaySales.length,
      recentSales: recentSales.take(8).toList(),
      salesByDay: salesByDay,
      stockAlerts: _alertsFor(now),
      outstandingTotal: receivables.fold<double>(
        0,
        (sum, item) => sum + item.amountDue,
      ),
      overdueTotal: receivables
          .where((item) => item.isOverdueOn(now))
          .fold<double>(0, (sum, item) => sum + item.amountDue),
      receivables: receivables,
      todayCollectionsTotal: todayCollections.fold<double>(
        0,
        (sum, item) => sum + item.amount,
      ),
      todayCollectionsCount: todayCollections.length,
      recentCollections: recentCollections.take(8).toList(),
    );
  }

  @override
  Future<List<Sale>> listSales() async {
    final sales = [..._sales]..sort((a, b) => b.billedAt.compareTo(a.billedAt));
    return sales;
  }

  @override
  Future<List<StockItem>> listStock() async => List.unmodifiable(_stock);

  @override
  Future<List<StockAlert>> listStockAlerts() async => _alertsFor(_now());

  @override
  Future<List<Receivable>> listReceivables() async {
    final items = [..._receivables]
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return items;
  }

  @override
  Future<List<Collection>> listCollections() async {
    final items = [..._collections]
      ..sort((a, b) => b.collectedAt.compareTo(a.collectedAt));
    return items;
  }

  @override
  Future<List<ReorderSuggestion>> suggestPurchaseOrder() async {
    final suggestions = <ReorderSuggestion>[];
    for (final item in _stock) {
      final sold = _soldLast7Days(item.sku);
      final suggested = suggestedOrderQuantity(
        quantityOnHand: item.quantity,
        reorderLevel: item.reorderLevel,
        soldLast7Days: sold,
      );
      if (suggested > 0) {
        suggestions.add(
          ReorderSuggestion(
            item: item,
            soldLast7Days: sold,
            suggestedQuantity: suggested,
          ),
        );
      }
    }
    suggestions.sort(
      (a, b) => b.suggestedQuantity.compareTo(a.suggestedQuantity),
    );
    return suggestions;
  }

  @override
  Future<List<ShortageItem>> shortageReport() async {
    final items = <ShortageItem>[];
    for (final item in _stock) {
      if (item.quantity > item.reorderLevel) {
        continue;
      }
      items.add(
        ShortageItem(
          item: item,
          kind: item.quantity == 0
              ? ShortageKind.short
              : ShortageKind.belowReorder,
          shortfall: item.reorderLevel - item.quantity,
          soldLast7Days: _soldLast7Days(item.sku),
        ),
      );
    }
    items.sort((a, b) => b.shortfall.compareTo(a.shortfall));
    return items;
  }

  @override
  Future<List<SuddenSale>> suddenSales() async {
    final items = <SuddenSale>[];
    for (final item in _stock) {
      final todayQuantity = _soldOn(item.sku, _today);
      final previousDailyAverage = _previousDailyAverage(item.sku);
      if (isSuddenSale(
        todayQuantity: todayQuantity,
        previousDailyAverage: previousDailyAverage,
      )) {
        items.add(
          SuddenSale(
            item: item,
            todayQuantity: todayQuantity,
            previousDailyAverage: previousDailyAverage,
          ),
        );
      }
    }
    items.sort((a, b) => b.todayQuantity.compareTo(a.todayQuantity));
    return items;
  }

  @override
  Future<List<PurchaseOrder>> listPurchaseOrders() async =>
      List.unmodifiable(_purchaseOrders);

  @override
  Future<List<String>> listSuppliers() async => suppliers;

  @override
  Future<PurchaseOrder> createAutoPurchaseOrder({
    required String supplierName,
  }) async {
    final suggestions = await suggestPurchaseOrder();
    return _storeOrder(
      supplierName: supplierName,
      source: PurchaseOrderSource.auto,
      lines: [
        for (final suggestion in suggestions)
          PurchaseOrderLine(
            sku: suggestion.item.sku,
            productName: suggestion.item.productName,
            quantity: suggestion.suggestedQuantity,
            unit: suggestion.item.unit,
            soldLast7Days: suggestion.soldLast7Days,
            quantityOnHand: suggestion.item.quantity,
            reorderLevel: suggestion.item.reorderLevel,
          ),
      ],
    );
  }

  @override
  Future<PurchaseOrder> createPurchaseOrder({
    required String supplierName,
    required List<PurchaseOrderDraftLine> lines,
  }) async {
    final stockBySku = {for (final item in _stock) item.sku: item};
    final orderLines = <PurchaseOrderLine>[];
    for (final line in lines) {
      if (line.quantity <= 0) {
        continue;
      }
      final item = stockBySku[line.sku];
      if (item == null) {
        throw ArgumentError('Unknown item ${line.sku}.');
      }
      orderLines.add(
        PurchaseOrderLine(
          sku: item.sku,
          productName: item.productName,
          quantity: line.quantity,
          unit: item.unit,
          soldLast7Days: _soldLast7Days(item.sku),
          quantityOnHand: item.quantity,
          reorderLevel: item.reorderLevel,
        ),
      );
    }
    return _storeOrder(
      supplierName: supplierName,
      source: PurchaseOrderSource.manual,
      lines: orderLines,
    );
  }
}
