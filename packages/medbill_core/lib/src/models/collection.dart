enum CollectionMethod { cash, upi, cheque, bankTransfer }

class Collection {
  const Collection({
    required this.id,
    required this.customerName,
    required this.amount,
    required this.collectedAt,
    required this.method,
    this.reference,
    this.billId,
    this.invoiceNumber,
  });

  final String id;
  final String customerName;
  final double amount;
  final DateTime collectedAt;
  final CollectionMethod method;
  final String? reference;
  final String? billId;
  final String? invoiceNumber;

  String get methodLabel => switch (method) {
    CollectionMethod.cash => 'Cash',
    CollectionMethod.upi => 'UPI',
    CollectionMethod.cheque => 'Cheque',
    CollectionMethod.bankTransfer => 'Bank transfer',
  };
}
