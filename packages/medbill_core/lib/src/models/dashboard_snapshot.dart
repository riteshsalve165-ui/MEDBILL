import 'collection.dart';
import 'receivable.dart';
import 'sale.dart';
import 'stock_item.dart';

class DailySalesTotal {
  const DailySalesTotal({required this.day, required this.amount});

  final DateTime day;
  final double amount;
}

/// Owner dashboard figures derived from bills, stock, accounts, and collections.
///
/// Billing, Salesman, Client, Stock checking, and Delivery apps will later read
/// and write the same records through [MedbillRepository].
class DashboardSnapshot {
  const DashboardSnapshot({
    required this.asOf,
    required this.todaySalesTotal,
    required this.todaySalesCount,
    required this.recentSales,
    required this.salesByDay,
    required this.stockAlerts,
    required this.outstandingTotal,
    required this.overdueTotal,
    required this.receivables,
    required this.todayCollectionsTotal,
    required this.todayCollectionsCount,
    required this.recentCollections,
  });

  final DateTime asOf;
  final double todaySalesTotal;
  final int todaySalesCount;
  final List<Sale> recentSales;
  final List<DailySalesTotal> salesByDay;
  final List<StockAlert> stockAlerts;
  final double outstandingTotal;
  final double overdueTotal;
  final List<Receivable> receivables;
  final double todayCollectionsTotal;
  final int todayCollectionsCount;
  final List<Collection> recentCollections;
}
