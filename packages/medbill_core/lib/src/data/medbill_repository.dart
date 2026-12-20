import '../models/bill.dart';
import '../models/collection.dart';
import '../models/dashboard_snapshot.dart';
import '../models/party.dart';
import '../models/purchase_order.dart';
import '../models/receivable.dart';
import '../models/sale.dart';
import '../models/stock_item.dart';

/// Shared read and write API for MedBill records.
///
/// Owner and Billing use [LiveErpRepository] for live ERP view. Sample data
/// remains available for tests. Save Bill, Payment, and Purchase Order writes
/// are not in the mobile API yet.
abstract class MedbillRepository {
  /// False when Save Bill, Payment, and Purchase Order cannot be stored on ERP.
  bool get supportsErpWrites;

  Future<DashboardSnapshot> loadDashboard();

  Future<List<Sale>> listSales();

  Future<List<StockItem>> listStock({String query = ''});

  Future<List<Party>> listParties({String query = ''});

  Future<List<StockAlert>> listStockAlerts();

  Future<List<Receivable>> listReceivables();

  Future<List<Collection>> listCollections();

  Future<List<ReorderSuggestion>> suggestPurchaseOrder();

  Future<List<ShortageItem>> shortageReport();

  Future<List<SuddenSale>> suddenSales();

  Future<List<PurchaseOrder>> listPurchaseOrders();

  Future<List<String>> listSuppliers();

  Future<PurchaseOrder> createAutoPurchaseOrder({required String supplierName});

  Future<PurchaseOrder> createPurchaseOrder({
    required String supplierName,
    required List<PurchaseOrderDraftLine> lines,
  });

  Future<List<Bill>> listBills();

  Future<Bill> getBill(String id);

  Future<List<BillPayment>> listBillPayments(String billId);

  Future<List<BillCatalogItem>> listBillCatalog();

  Future<List<String>> listCustomers();

  Future<Bill> createBill({
    required String customerName,
    required List<BillDraftLine> lines,
    DateTime? dueDate,
  });

  Future<Bill> recordPayment({
    required String billId,
    required double amount,
    required CollectionMethod method,
    String? reference,
  });
}
