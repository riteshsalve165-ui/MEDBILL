import 'stock_item.dart';

enum PurchaseOrderSource { auto, manual }

enum PurchaseOrderStatus { submitted }

class PurchaseOrderLine {
  const PurchaseOrderLine({
    required this.sku,
    required this.productName,
    required this.quantity,
    required this.unit,
    this.soldLast7Days,
    this.quantityOnHand,
    this.reorderLevel,
  });

  final String sku;
  final String productName;
  final int quantity;
  final String unit;
  final int? soldLast7Days;
  final int? quantityOnHand;
  final int? reorderLevel;
}

class PurchaseOrder {
  const PurchaseOrder({
    required this.id,
    required this.poNumber,
    required this.supplierName,
    required this.createdAt,
    required this.source,
    required this.status,
    required this.lines,
  });

  final String id;
  final String poNumber;
  final String supplierName;
  final DateTime createdAt;
  final PurchaseOrderSource source;
  final PurchaseOrderStatus status;
  final List<PurchaseOrderLine> lines;

  int get totalQuantity =>
      lines.fold<int>(0, (sum, line) => sum + line.quantity);

  String get sourceLabel => switch (source) {
    PurchaseOrderSource.auto => 'Auto',
    PurchaseOrderSource.manual => 'Manual',
  };

  String get statusLabel => 'Submitted';
}

class ReorderSuggestion {
  const ReorderSuggestion({
    required this.item,
    required this.soldLast7Days,
    required this.suggestedQuantity,
  });

  final StockItem item;
  final int soldLast7Days;
  final int suggestedQuantity;
}

enum ShortageKind { short, belowReorder }

class ShortageItem {
  const ShortageItem({
    required this.item,
    required this.kind,
    required this.shortfall,
    required this.soldLast7Days,
  });

  final StockItem item;
  final ShortageKind kind;
  final int shortfall;
  final int soldLast7Days;

  String get kindLabel => switch (kind) {
    ShortageKind.short => 'Short',
    ShortageKind.belowReorder => 'Below reorder',
  };
}

class SuddenSale {
  const SuddenSale({
    required this.item,
    required this.todayQuantity,
    required this.previousDailyAverage,
  });

  final StockItem item;
  final int todayQuantity;
  final double previousDailyAverage;

  String get jumpLabel {
    if (previousDailyAverage <= 0) {
      return 'No sales in the previous 6 days';
    }
    final times = todayQuantity / previousDailyAverage;
    return '${times.toStringAsFixed(1)}× the previous daily average';
  }
}

class PurchaseOrderDraftLine {
  const PurchaseOrderDraftLine({required this.sku, required this.quantity});

  final String sku;
  final int quantity;
}
