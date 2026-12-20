enum SaleStatus { paid, partial, unpaid }

class SaleLine {
  const SaleLine({
    required this.sku,
    required this.productName,
    required this.quantity,
    required this.unit,
  });

  final String sku;
  final String productName;
  final int quantity;
  final String unit;
}

class Sale {
  const Sale({
    required this.id,
    required this.invoiceNumber,
    required this.customerName,
    required this.billedAt,
    required this.amount,
    required this.itemCount,
    required this.status,
    this.lines = const [],
  });

  final String id;
  final String invoiceNumber;
  final String customerName;
  final DateTime billedAt;
  final double amount;
  final int itemCount;
  final SaleStatus status;
  final List<SaleLine> lines;

  String get statusLabel => switch (status) {
    SaleStatus.paid => 'Paid',
    SaleStatus.partial => 'Partial',
    SaleStatus.unpaid => 'Unpaid',
  };
}
