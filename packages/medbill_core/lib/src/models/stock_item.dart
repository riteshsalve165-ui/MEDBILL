enum StockAlertKind { lowStock, nearExpiry, expired }

class StockItem {
  const StockItem({
    required this.sku,
    required this.productName,
    required this.batchNumber,
    required this.quantity,
    required this.reorderLevel,
    required this.unit,
    required this.expiresOn,
  });

  final String sku;
  final String productName;
  final String batchNumber;
  final int quantity;
  final int reorderLevel;
  final String unit;
  final DateTime expiresOn;

  bool get isLowStock => quantity <= reorderLevel;

  bool isExpiredOn(DateTime day) =>
      !expiresOn.isAfter(DateTime(day.year, day.month, day.day));

  bool isNearExpiryOn(DateTime day, {int withinDays = 45}) {
    if (isExpiredOn(day)) {
      return false;
    }
    final horizon = DateTime(
      day.year,
      day.month,
      day.day,
    ).add(Duration(days: withinDays));
    return !expiresOn.isAfter(horizon);
  }
}

class StockAlert {
  const StockAlert({required this.item, required this.kind});

  final StockItem item;
  final StockAlertKind kind;

  String get kindLabel => switch (kind) {
    StockAlertKind.lowStock => 'Low stock',
    StockAlertKind.nearExpiry => 'Near expiry',
    StockAlertKind.expired => 'Expired',
  };

  String get detail {
    final qty = '${item.quantity} ${item.unit}';
    return switch (kind) {
      StockAlertKind.lowStock => '$qty left · reorder at ${item.reorderLevel}',
      StockAlertKind.nearExpiry =>
        '$qty · batch ${item.batchNumber} expires soon',
      StockAlertKind.expired =>
        '$qty · batch ${item.batchNumber} is past expiry',
    };
  }
}
