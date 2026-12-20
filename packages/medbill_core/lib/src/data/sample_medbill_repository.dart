import '../billing/bill_math.dart';
import '../format/dates.dart';
import '../models/bill.dart';
import '../models/collection.dart';
import '../models/dashboard_snapshot.dart';
import '../models/party.dart';
import '../models/purchase_order.dart';
import '../models/receivable.dart';
import '../models/sale.dart';
import '../models/stock_item.dart';
import '../purchasing/purchasing_math.dart';
import 'medbill_repository.dart';

/// In-memory sample data shared by the Owner and Billing apps.
///
/// There is no MedBill backend yet. Dates are generated relative to [now] so
/// the dashboard always shows a current trading day. Bills and payments created
/// in the Billing app are the same records Owner sales, receivables, and
/// collections read. Replace this class with a network repository when the
/// shared backend is ready; keep [MedbillRepository] as the app-facing contract.
class SampleMedbillRepository implements MedbillRepository {
  SampleMedbillRepository({DateTime Function()? now})
    : _now = now ?? DateTime.now {
    _bills = _seedBills();
    _payments = _seedPayments();
    _applySeedPayments();
    _invoiceSequence = 2423;
    _paymentSequence = 40;
  }

  final DateTime Function() _now;
  late final List<Bill> _bills;
  late final List<BillPayment> _payments;
  final List<PurchaseOrder> _purchaseOrders = [];
  int _poSequence = 1001;
  late int _invoiceSequence;
  late int _paymentSequence;

  static const suppliers = <String>[
    'Apex Pharma Supply',
    'MediSource Distributors',
  ];

  /// Default selling rates and GST used when a billing user adds an item.
  static const catalogDefaults = <String, ({double rate, double gstPercent})>{
    'PCM-650': (rate: 820, gstPercent: 12),
    'AMX-500': (rate: 940, gstPercent: 12),
    'ORS-21': (rate: 180, gstPercent: 12),
    'CTZ-10': (rate: 310, gstPercent: 12),
    'AZI-500': (rate: 760, gstPercent: 12),
    'INS-GLR': (rate: 1450, gstPercent: 5),
    'GLV-M': (rate: 420, gstPercent: 18),
    'VTD-60': (rate: 390, gstPercent: 18),
    'CF-100': (rate: 210, gstPercent: 12),
  };

  DateTime get _today {
    final value = _now();
    return DateTime(value.year, value.month, value.day);
  }

  DateTime _at(int daysAgo, int hour, int minute) {
    return _today
        .subtract(Duration(days: daysAgo))
        .add(Duration(hours: hour, minutes: minute));
  }

  StockItem _stockItem(String sku) =>
      _stock.firstWhere((stock) => stock.sku == sku);

  List<BillLine> _allocateSampleLines(
    double grandTotal,
    List<({String sku, int quantity})> specs,
  ) {
    final weights = <double>[];
    for (final spec in specs) {
      final defaults = catalogDefaults[spec.sku]!;
      weights.add(
        spec.quantity * defaults.rate * (1 + defaults.gstPercent / 100),
      );
    }
    final weightSum = weights.fold<double>(0, (sum, value) => sum + value);
    var remaining = grandTotal;
    final lines = <BillLine>[];
    for (var i = 0; i < specs.length; i++) {
      final spec = specs[i];
      final item = _stockItem(spec.sku);
      final gstPercent = catalogDefaults[spec.sku]!.gstPercent;
      final lineTotal = i == specs.length - 1
          ? roundMoney(remaining)
          : roundMoney(grandTotal * weights[i] / weightSum);
      remaining = roundMoney(remaining - lineTotal);
      final gstAmount = roundMoney(lineTotal * gstPercent / (100 + gstPercent));
      final taxableAmount = roundMoney(lineTotal - gstAmount);
      lines.add(
        BillLine(
          sku: item.sku,
          productName: item.productName,
          quantity: spec.quantity,
          unit: item.unit,
          rate: roundMoney(taxableAmount / spec.quantity),
          gstPercent: gstPercent,
          taxableAmount: taxableAmount,
          gstAmount: gstAmount,
          lineTotal: lineTotal,
        ),
      );
    }
    return lines;
  }

  Bill _sampleBill({
    required String id,
    required String invoiceNumber,
    required String customerName,
    required DateTime billedAt,
    required DateTime dueDate,
    required double grandTotal,
    required List<({String sku, int quantity})> lines,
  }) {
    final billLines = _allocateSampleLines(grandTotal, lines);
    final taxableTotal = roundMoney(
      billLines.fold<double>(0, (sum, line) => sum + line.taxableAmount),
    );
    final gstTotal = roundMoney(
      billLines.fold<double>(0, (sum, line) => sum + line.gstAmount),
    );
    return Bill(
      id: id,
      invoiceNumber: invoiceNumber,
      customerName: customerName,
      billedAt: billedAt,
      dueDate: dueDate,
      lines: billLines,
      taxableTotal: taxableTotal,
      gstTotal: gstTotal,
      grandTotal: grandTotal,
      paidAmount: 0,
    );
  }

  List<Bill> _seedBills() => [
    _sampleBill(
      id: 's-101',
      invoiceNumber: 'INV-2418',
      customerName: 'City Care Pharmacy',
      billedAt: _at(0, 9, 15),
      dueDate: _today.add(const Duration(days: 7)),
      grandTotal: 12480,
      lines: [
        (sku: 'PCM-650', quantity: 8),
        (sku: 'AMX-500', quantity: 4),
        (sku: 'ORS-21', quantity: 2),
      ],
    ),
    _sampleBill(
      id: 's-102',
      invoiceNumber: 'INV-2419',
      customerName: 'Sunrise Clinic',
      billedAt: _at(0, 10, 40),
      dueDate: _today.subtract(const Duration(days: 1)),
      grandTotal: 8650,
      lines: [(sku: 'AZI-500', quantity: 6), (sku: 'CTZ-10', quantity: 3)],
    ),
    _sampleBill(
      id: 's-103',
      invoiceNumber: 'INV-2420',
      customerName: 'Green Leaf Medicals',
      billedAt: _at(0, 12, 5),
      dueDate: _today.add(const Duration(days: 6)),
      grandTotal: 15220,
      lines: [
        (sku: 'PCM-650', quantity: 6),
        (sku: 'VTD-60', quantity: 4),
        (sku: 'INS-GLR', quantity: 2),
        (sku: 'GLV-M', quantity: 6),
      ],
    ),
    _sampleBill(
      id: 's-104',
      invoiceNumber: 'INV-2421',
      customerName: 'Hope Hospital Stores',
      billedAt: _at(0, 14, 20),
      dueDate: _today.add(const Duration(days: 7)),
      grandTotal: 7340,
      lines: [(sku: 'AMX-500', quantity: 3), (sku: 'ORS-21', quantity: 4)],
    ),
    _sampleBill(
      id: 's-105',
      invoiceNumber: 'INV-2422',
      customerName: 'Wellness Point Chemist',
      billedAt: _at(0, 16, 10),
      dueDate: _today.add(const Duration(days: 4)),
      grandTotal: 4980,
      lines: [
        (sku: 'AZI-500', quantity: 5),
        (sku: 'PCM-650', quantity: 1),
        (sku: 'CF-100', quantity: 4),
      ],
    ),
    _sampleBill(
      id: 's-091',
      invoiceNumber: 'INV-2410',
      customerName: 'City Care Pharmacy',
      billedAt: _at(1, 11, 0),
      dueDate: _today.add(const Duration(days: 6)),
      grandTotal: 11040,
      lines: [
        (sku: 'PCM-650', quantity: 4),
        (sku: 'AMX-500', quantity: 3),
        (sku: 'ORS-21', quantity: 5),
      ],
    ),
    _sampleBill(
      id: 's-092',
      invoiceNumber: 'INV-2411',
      customerName: 'Northside Pharmacy',
      billedAt: _at(1, 15, 30),
      dueDate: _today.subtract(const Duration(days: 8)),
      grandTotal: 6780,
      lines: [
        (sku: 'CTZ-10', quantity: 2),
        (sku: 'VTD-60', quantity: 2),
        (sku: 'GLV-M', quantity: 4),
      ],
    ),
    _sampleBill(
      id: 's-093',
      invoiceNumber: 'INV-2412',
      customerName: 'Sunrise Clinic',
      billedAt: _at(1, 17, 45),
      dueDate: _today.add(const Duration(days: 6)),
      grandTotal: 9320,
      lines: [
        (sku: 'AZI-500', quantity: 2),
        (sku: 'INS-GLR', quantity: 1),
        (sku: 'PCM-650', quantity: 3),
        (sku: 'ORS-21', quantity: 4),
      ],
    ),
    _sampleBill(
      id: 's-081',
      invoiceNumber: 'INV-2402',
      customerName: 'Green Leaf Medicals',
      billedAt: _at(2, 10, 20),
      dueDate: _today.add(const Duration(days: 5)),
      grandTotal: 14110,
      lines: [
        (sku: 'PCM-650', quantity: 5),
        (sku: 'AMX-500', quantity: 4),
        (sku: 'ORS-21', quantity: 7),
      ],
    ),
    _sampleBill(
      id: 's-082',
      invoiceNumber: 'INV-2403',
      customerName: 'Hope Hospital Stores',
      billedAt: _at(2, 13, 50),
      dueDate: _today.subtract(const Duration(days: 3)),
      grandTotal: 18840,
      lines: [
        (sku: 'AZI-500', quantity: 3),
        (sku: 'VTD-60', quantity: 3),
        (sku: 'INS-GLR', quantity: 2),
        (sku: 'GLV-M', quantity: 5),
        (sku: 'CTZ-10', quantity: 4),
        (sku: 'AMX-500', quantity: 4),
        (sku: 'CF-100', quantity: 2),
      ],
    ),
    _sampleBill(
      id: 's-071',
      invoiceNumber: 'INV-2394',
      customerName: 'Wellness Point Chemist',
      billedAt: _at(3, 9, 40),
      dueDate: _today.add(const Duration(days: 4)),
      grandTotal: 7560,
      lines: [(sku: 'PCM-650', quantity: 3), (sku: 'ORS-21', quantity: 5)],
    ),
    _sampleBill(
      id: 's-072',
      invoiceNumber: 'INV-2395',
      customerName: 'City Care Pharmacy',
      billedAt: _at(3, 16, 5),
      dueDate: _today.add(const Duration(days: 4)),
      grandTotal: 10290,
      lines: [
        (sku: 'AMX-500', quantity: 4),
        (sku: 'AZI-500', quantity: 2),
        (sku: 'VTD-60', quantity: 2),
        (sku: 'GLV-M', quantity: 3),
      ],
    ),
    _sampleBill(
      id: 's-061',
      invoiceNumber: 'INV-2388',
      customerName: 'Northside Pharmacy',
      billedAt: _at(4, 12, 15),
      dueDate: _today.subtract(const Duration(days: 12)),
      grandTotal: 8450,
      lines: [
        (sku: 'PCM-650', quantity: 3),
        (sku: 'CTZ-10', quantity: 2),
        (sku: 'ORS-21', quantity: 4),
      ],
    ),
    _sampleBill(
      id: 's-051',
      invoiceNumber: 'INV-2380',
      customerName: 'Sunrise Clinic',
      billedAt: _at(5, 11, 25),
      dueDate: _today.add(const Duration(days: 2)),
      grandTotal: 12670,
      lines: [
        (sku: 'AMX-500', quantity: 5),
        (sku: 'AZI-500', quantity: 2),
        (sku: 'VTD-60', quantity: 3),
        (sku: 'INS-GLR', quantity: 1),
        (sku: 'GLV-M', quantity: 2),
      ],
    ),
    _sampleBill(
      id: 's-041',
      invoiceNumber: 'INV-2372',
      customerName: 'Hope Hospital Stores',
      billedAt: _at(6, 14, 0),
      dueDate: _today.add(const Duration(days: 1)),
      grandTotal: 16320,
      lines: [
        (sku: 'PCM-650', quantity: 6),
        (sku: 'ORS-21', quantity: 8),
        (sku: 'AMX-500', quantity: 3),
        (sku: 'CTZ-10', quantity: 2),
        (sku: 'CF-100', quantity: 2),
      ],
    ),
  ];

  Bill _billByInvoice(String invoiceNumber) =>
      _bills.firstWhere((bill) => bill.invoiceNumber == invoiceNumber);

  BillPayment _payment({
    required String id,
    required String invoiceNumber,
    required double amount,
    required DateTime paidAt,
    required CollectionMethod method,
    String? reference,
  }) {
    final bill = _billByInvoice(invoiceNumber);
    return BillPayment(
      id: id,
      billId: bill.id,
      invoiceNumber: invoiceNumber,
      customerName: bill.customerName,
      amount: amount,
      paidAt: paidAt,
      method: method,
      reference: reference,
    );
  }

  List<BillPayment> _seedPayments() => [
    _payment(
      id: 'c-31',
      invoiceNumber: 'INV-2418',
      amount: 12480,
      paidAt: _at(0, 9, 40),
      method: CollectionMethod.upi,
      reference: 'UPI-88421',
    ),
    _payment(
      id: 'c-32',
      invoiceNumber: 'INV-2421',
      amount: 7340,
      paidAt: _at(0, 14, 35),
      method: CollectionMethod.bankTransfer,
      reference: 'NEFT-19022',
    ),
    _payment(
      id: 'c-33',
      invoiceNumber: 'INV-2419',
      amount: 5000,
      paidAt: _at(0, 11, 10),
      method: CollectionMethod.cash,
    ),
    _payment(
      id: 'c-21',
      invoiceNumber: 'INV-2410',
      amount: 11040,
      paidAt: _at(1, 12, 5),
      method: CollectionMethod.upi,
      reference: 'UPI-88310',
    ),
    _payment(
      id: 'c-22',
      invoiceNumber: 'INV-2412',
      amount: 9320,
      paidAt: _at(1, 18, 0),
      method: CollectionMethod.cheque,
      reference: 'CHQ-4419',
    ),
    _payment(
      id: 'c-11',
      invoiceNumber: 'INV-2402',
      amount: 14110,
      paidAt: _at(2, 16, 20),
      method: CollectionMethod.bankTransfer,
      reference: 'NEFT-18940',
    ),
    _payment(
      id: 'c-01',
      invoiceNumber: 'INV-2394',
      amount: 7560,
      paidAt: _at(3, 10, 15),
      method: CollectionMethod.cash,
    ),
    _payment(
      id: 'c-23',
      invoiceNumber: 'INV-2411',
      amount: 4000,
      paidAt: _at(1, 16, 10),
      method: CollectionMethod.cash,
    ),
    _payment(
      id: 'c-12',
      invoiceNumber: 'INV-2395',
      amount: 10290,
      paidAt: _at(3, 16, 40),
      method: CollectionMethod.upi,
      reference: 'UPI-88102',
    ),
    _payment(
      id: 'c-02',
      invoiceNumber: 'INV-2388',
      amount: 5000,
      paidAt: _at(4, 13, 0),
      method: CollectionMethod.upi,
      reference: 'UPI-87990',
    ),
    _payment(
      id: 'c-03',
      invoiceNumber: 'INV-2380',
      amount: 12670,
      paidAt: _at(5, 12, 10),
      method: CollectionMethod.bankTransfer,
      reference: 'NEFT-18770',
    ),
    _payment(
      id: 'c-04',
      invoiceNumber: 'INV-2372',
      amount: 16320,
      paidAt: _at(6, 15, 20),
      method: CollectionMethod.cheque,
      reference: 'CHQ-4301',
    ),
  ];

  void _applySeedPayments() {
    for (final payment in _payments) {
      final index = _bills.indexWhere((bill) => bill.id == payment.billId);
      final bill = _bills[index];
      _bills[index] = bill.copyWith(
        paidAmount: roundMoney(bill.paidAmount + payment.amount),
      );
    }
  }

  List<Sale> get _sales => [for (final bill in _bills) bill.toSale()];

  List<Receivable> get _receivables {
    const seedIds = {
      'INV-2420': 'r-01',
      'INV-2422': 'r-02',
      'INV-2419': 'r-03',
      'INV-2403': 'r-04',
      'INV-2411': 'r-05',
      'INV-2388': 'r-06',
    };
    return [
      for (final bill in _bills)
        if (bill.outstandingAmount > 0)
          Receivable(
            id: seedIds[bill.invoiceNumber] ?? 'r-${bill.invoiceNumber}',
            customerName: bill.customerName,
            invoiceNumber: bill.invoiceNumber,
            amountDue: bill.outstandingAmount,
            dueDate: bill.dueDate,
          ),
    ];
  }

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

  List<Collection> get _collections => [
    for (final payment in _payments) payment.toCollection(),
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

  Bill _requireBill(String id) {
    return _bills.firstWhere(
      (bill) => bill.id == id,
      orElse: () => throw ArgumentError('Bill $id was not found.'),
    );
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
  bool get supportsErpWrites => true;

  @override
  Future<List<StockItem>> listStock({String query = ''}) async {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) {
      return List.unmodifiable(_stock);
    }
    return [
      for (final item in _stock)
        if (item.sku.toLowerCase().contains(needle) ||
            item.productName.toLowerCase().contains(needle) ||
            item.batchNumber.toLowerCase().contains(needle))
          item,
    ];
  }

  @override
  Future<List<Party>> listParties({String query = ''}) async {
    final names = {for (final bill in _bills) bill.customerName};
    final needle = query.trim().toLowerCase();
    return [
      for (final name in names)
        if (needle.isEmpty || name.toLowerCase().contains(needle))
          Party(id: name, name: name, kind: 'customer'),
    ];
  }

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

  @override
  Future<List<Bill>> listBills() async {
    final bills = [..._bills]..sort((a, b) => b.billedAt.compareTo(a.billedAt));
    return bills;
  }

  @override
  Future<Bill> getBill(String id) async => _requireBill(id);

  @override
  Future<List<BillPayment>> listBillPayments(String billId) async {
    final payments =
        _payments.where((payment) => payment.billId == billId).toList()
          ..sort((a, b) => b.paidAt.compareTo(a.paidAt));
    return payments;
  }

  @override
  Future<List<BillCatalogItem>> listBillCatalog() async {
    return [
      for (final item in _stock)
        BillCatalogItem(
          sku: item.sku,
          productName: item.productName,
          unit: item.unit,
          defaultRate: catalogDefaults[item.sku]!.rate,
          gstPercent: catalogDefaults[item.sku]!.gstPercent,
          quantityOnHand: item.quantity,
        ),
    ];
  }

  @override
  Future<List<String>> listCustomers() async {
    final names = {for (final bill in _bills) bill.customerName}.toList()
      ..sort();
    return names;
  }

  @override
  Future<Bill> createBill({
    required String customerName,
    required List<BillDraftLine> lines,
    DateTime? dueDate,
  }) async {
    final customer = customerName.trim();
    if (customer.isEmpty) {
      throw ArgumentError('Enter a customer name.');
    }
    final billLines = <BillLine>[];
    for (final draft in lines) {
      if (draft.quantity <= 0) {
        continue;
      }
      if (draft.rate <= 0) {
        throw ArgumentError('Enter a rate greater than zero.');
      }
      if (draft.gstPercent < 0) {
        throw ArgumentError('GST cannot be negative.');
      }
      final StockItem item;
      try {
        item = _stockItem(draft.sku);
      } on StateError {
        throw ArgumentError('Unknown item ${draft.sku}.');
      }
      final amounts = computeLineAmounts(
        quantity: draft.quantity,
        rate: draft.rate,
        gstPercent: draft.gstPercent,
      );
      billLines.add(
        BillLine(
          sku: item.sku,
          productName: item.productName,
          quantity: draft.quantity,
          unit: item.unit,
          rate: draft.rate,
          gstPercent: draft.gstPercent,
          taxableAmount: amounts.taxableAmount,
          gstAmount: amounts.gstAmount,
          lineTotal: amounts.lineTotal,
        ),
      );
    }
    if (billLines.isEmpty) {
      throw ArgumentError('Add at least one item to the bill.');
    }
    final totals = sumLineAmounts([
      for (final line in billLines)
        LineAmounts(
          taxableAmount: line.taxableAmount,
          gstAmount: line.gstAmount,
          lineTotal: line.lineTotal,
        ),
    ]);
    final billedAt = _now();
    final bill = Bill(
      id: 's-$_invoiceSequence',
      invoiceNumber: 'INV-$_invoiceSequence',
      customerName: customer,
      billedAt: billedAt,
      dueDate: dueDate ?? _today.add(const Duration(days: 7)),
      lines: billLines,
      taxableTotal: totals.taxableTotal,
      gstTotal: totals.gstTotal,
      grandTotal: totals.grandTotal,
      paidAmount: 0,
    );
    _invoiceSequence += 1;
    _bills.insert(0, bill);
    return bill;
  }

  @override
  Future<Bill> recordPayment({
    required String billId,
    required double amount,
    required CollectionMethod method,
    String? reference,
  }) async {
    final index = _bills.indexWhere((bill) => bill.id == billId);
    if (index < 0) {
      throw ArgumentError('Bill $billId was not found.');
    }
    final bill = _bills[index];
    final paid = roundMoney(amount);
    if (paid <= 0) {
      throw ArgumentError('Enter a payment amount greater than zero.');
    }
    if (paid - bill.outstandingAmount > 0.001) {
      throw ArgumentError(
        'Payment cannot be more than the outstanding amount.',
      );
    }
    final payment = BillPayment(
      id: 'c-$_paymentSequence',
      billId: bill.id,
      invoiceNumber: bill.invoiceNumber,
      customerName: bill.customerName,
      amount: paid,
      paidAt: _now(),
      method: method,
      reference: (reference == null || reference.trim().isEmpty)
          ? null
          : reference.trim(),
    );
    _paymentSequence += 1;
    _payments.insert(0, payment);
    final updated = bill.copyWith(
      paidAmount: roundMoney(bill.paidAmount + paid),
    );
    _bills[index] = updated;
    return updated;
  }
}
