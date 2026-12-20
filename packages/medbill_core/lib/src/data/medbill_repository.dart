import '../models/collection.dart';
import '../models/dashboard_snapshot.dart';
import '../models/receivable.dart';
import '../models/sale.dart';
import '../models/stock_item.dart';

/// Shared read API for MedBill records.
///
/// Version 1 uses [SampleMedbillRepository]. A later backend implementation
/// should keep this contract so Billing, Salesman, Client, Stock checking,
/// Delivery, and Owner apps all see the same bills, stock, accounts, and
/// collections.
abstract class MedbillRepository {
  Future<DashboardSnapshot> loadDashboard();

  Future<List<Sale>> listSales();

  Future<List<StockItem>> listStock();

  Future<List<StockAlert>> listStockAlerts();

  Future<List<Receivable>> listReceivables();

  Future<List<Collection>> listCollections();
}
