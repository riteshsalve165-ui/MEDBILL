enum SaleStatus { paid, partial, unpaid }

class Sale {
  const Sale({
    required this.id,
    required this.invoiceNumber,
    required this.customerName,
    required this.billedAt,
    required this.amount,
    required this.itemCount,
    required this.status,
  });

  final String id;
  final String invoiceNumber;
  final String customerName;
  final DateTime billedAt;
  final double amount;
  final int itemCount;
  final SaleStatus status;

  String get statusLabel => switch (status) {
    SaleStatus.paid => 'Paid',
    SaleStatus.partial => 'Partial',
    SaleStatus.unpaid => 'Unpaid',
  };
}
