import '../format/dates.dart';
import '../models/bill.dart';
import '../models/collection.dart';
import '../models/dashboard_snapshot.dart';
import '../models/erp_status.dart';
import '../models/party.dart';
import '../models/purchase_order.dart';
import '../models/receivable.dart';
import '../models/sale.dart';
import '../models/stock_item.dart';
import '../purchasing/purchasing_math.dart';
import '../erp/json_read.dart';
import '../erp/live_erp_client.dart';
import '../erp/live_erp_config.dart';
import '../erp/live_erp_mapper.dart';
import 'medbill_repository.dart';

/// Live view of the MedBill ERP mobile API.
///
/// Reads status, home, stock, parties, outstanding, and sales. Save Bill,
/// Payment, and Purchase Order are not in the mobile API yet, so those writes
/// throw and are never reported as saved.
class LiveErpRepository implements MedbillRepository {
  LiveErpRepository({required this.client, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final LiveErpClient client;
  final DateTime Function() _now;

  List<Sale> _sales = const [];
  List<Bill> _bills = const [];
  List<MappedStock> _stock = const [];

  DateTime get _today {
    final value = _now();
    return DateTime(value.year, value.month, value.day);
  }

  @override
  bool get supportsErpWrites => false;

  Future<ErpStatus> loadStatus() async {
    final payload = await client.get(LiveErpConfig.statusPath);
    final status = mapStatus(payload);
    if (status.firmName.isNotEmpty) {
      client.firmName = status.firmName;
    }
    return status;
  }

  @override
  Future<DashboardSnapshot> loadDashboard() async {
    dynamic home = <String, dynamic>{};
    try {
      home = await client.get(LiveErpConfig.homePath);
    } on LiveErpException {
      home = <String, dynamic>{};
    }
    final sales = await listSales();
    final stock = await listStock();
    final receivables = await listReceivables();
    final collections = mapCollections(home);
    return composeDashboard(
      now: _now(),
      home: home,
      sales: sales,
      stock: stock,
      receivables: receivables,
      collections: collections,
    );
  }

  @override
  Future<List<Sale>> listSales() async {
    final payload = await client.get(LiveErpConfig.salesPath);
    _sales = mapSales(payload);
    final rows = asList(payload, keys: const ['sales', 'bills', 'invoices']);
    _bills = [
      for (var i = 0; i < _sales.length; i++)
        billFromSale(
          _sales[i],
          raw: i < rows.length && rows[i] is Map ? asMap(rows[i]) : null,
        ),
    ];
    return List.unmodifiable(_sales);
  }

  @override
  Future<List<StockItem>> listStock({String query = ''}) async {
    final payload = await client.get(
      LiveErpConfig.stockPath,
      query: {'q': query},
    );
    _stock = mapStock(payload);
    return [for (final row in _stock) row.item];
  }

  @override
  Future<List<StockAlert>> listStockAlerts() async {
    final stock = await listStock();
    return alertsFor(stock, _now());
  }

  @override
  Future<List<Party>> listParties({String query = ''}) async {
    final payload = await client.get(
      LiveErpConfig.partiesPath,
      query: {'q': query},
    );
    return mapParties(payload);
  }

  @override
  Future<List<Receivable>> listReceivables() async {
    final payload = await client.get(LiveErpConfig.outstandingPath);
    final items = mapOutstanding(payload)
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return items;
  }

  @override
  Future<List<Collection>> listCollections() async {
    try {
      final home = await client.get(LiveErpConfig.homePath);
      return mapCollections(home);
    } on LiveErpException {
      return const [];
    }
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

  Future<void> _ensureSalesAndStock() async {
    if (_sales.isEmpty) {
      await listSales();
    }
    if (_stock.isEmpty) {
      await listStock();
    }
  }

  @override
  Future<List<ReorderSuggestion>> suggestPurchaseOrder() async {
    await _ensureSalesAndStock();
    final suggestions = <ReorderSuggestion>[];
    for (final row in _stock) {
      final sold = _soldLast7Days(row.item.sku);
      final suggested = suggestedOrderQuantity(
        quantityOnHand: row.item.quantity,
        reorderLevel: row.item.reorderLevel,
        soldLast7Days: sold,
      );
      if (suggested > 0) {
        suggestions.add(
          ReorderSuggestion(
            item: row.item,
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
    await _ensureSalesAndStock();
    final items = <ShortageItem>[];
    for (final row in _stock) {
      final item = row.item;
      if (item.reorderLevel <= 0 || item.quantity > item.reorderLevel) {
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
    await _ensureSalesAndStock();
    final items = <SuddenSale>[];
    for (final row in _stock) {
      final todayQuantity = _soldOn(row.item.sku, _today);
      final previousDailyAverage = _previousDailyAverage(row.item.sku);
      if (isSuddenSale(
        todayQuantity: todayQuantity,
        previousDailyAverage: previousDailyAverage,
      )) {
        items.add(
          SuddenSale(
            item: row.item,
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
  Future<List<PurchaseOrder>> listPurchaseOrders() async => const [];

  @override
  Future<List<String>> listSuppliers() async {
    final parties = await listParties();
    final suppliers = [
      for (final party in parties)
        if ((party.kind ?? '').toLowerCase().contains('supplier') ||
            (party.kind ?? '').toLowerCase().contains('vendor'))
          party.name,
    ];
    if (suppliers.isNotEmpty) {
      return suppliers;
    }
    return [for (final party in parties) party.name];
  }

  Never _unavailable(String message) {
    throw LiveErpException(message);
  }

  @override
  Future<PurchaseOrder> createAutoPurchaseOrder({
    required String supplierName,
  }) async {
    _unavailable(LiveErpConfig.savePurchaseOrderUnavailable);
  }

  @override
  Future<PurchaseOrder> createPurchaseOrder({
    required String supplierName,
    required List<PurchaseOrderDraftLine> lines,
  }) async {
    _unavailable(LiveErpConfig.savePurchaseOrderUnavailable);
  }

  @override
  Future<List<Bill>> listBills() async {
    if (_bills.isEmpty) {
      await listSales();
    }
    final bills = [..._bills]..sort((a, b) => b.billedAt.compareTo(a.billedAt));
    return bills;
  }

  @override
  Future<Bill> getBill(String id) async {
    final bills = await listBills();
    return bills.firstWhere(
      (bill) => bill.id == id || bill.invoiceNumber == id,
      orElse: () => throw ArgumentError('Bill $id was not found.'),
    );
  }

  @override
  Future<List<BillPayment>> listBillPayments(String billId) async {
    return const [];
  }

  @override
  Future<List<BillCatalogItem>> listBillCatalog() async {
    if (_stock.isEmpty) {
      await listStock();
    }
    return [
      for (final row in _stock)
        BillCatalogItem(
          sku: row.item.sku,
          productName: row.item.productName,
          unit: row.item.unit,
          defaultRate: row.rate,
          gstPercent: row.gstPercent,
          quantityOnHand: row.item.quantity,
        ),
    ];
  }

  @override
  Future<List<String>> listCustomers() async {
    final parties = await listParties();
    return [
      for (final party in parties)
        if (party.name.isNotEmpty) party.name,
    ];
  }

  @override
  Future<Bill> createBill({
    required String customerName,
    required List<BillDraftLine> lines,
    DateTime? dueDate,
  }) async {
    _unavailable(LiveErpConfig.saveBillUnavailable);
  }

  @override
  Future<Bill> recordPayment({
    required String billId,
    required double amount,
    required CollectionMethod method,
    String? reference,
  }) async {
    _unavailable(LiveErpConfig.savePaymentUnavailable);
  }
}
