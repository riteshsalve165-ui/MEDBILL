import 'collection.dart';
import 'sale.dart';

/// One billed product line, with quantity, rate, GST, and line total.
class BillLine {
  const BillLine({
    required this.sku,
    required this.productName,
    required this.quantity,
    required this.unit,
    required this.rate,
    required this.gstPercent,
    required this.taxableAmount,
    required this.gstAmount,
    required this.lineTotal,
  });

  final String sku;
  final String productName;
  final int quantity;
  final String unit;
  final double rate;
  final double gstPercent;
  final double taxableAmount;
  final double gstAmount;
  final double lineTotal;

  SaleLine toSaleLine() => SaleLine(
    sku: sku,
    productName: productName,
    quantity: quantity,
    unit: unit,
  );
}

/// Customer invoice shared by Billing, Owner, and later apps.
class Bill {
  const Bill({
    required this.id,
    required this.invoiceNumber,
    required this.customerName,
    required this.billedAt,
    required this.dueDate,
    required this.lines,
    required this.taxableTotal,
    required this.gstTotal,
    required this.grandTotal,
    required this.paidAmount,
  });

  final String id;
  final String invoiceNumber;
  final String customerName;
  final DateTime billedAt;
  final DateTime dueDate;
  final List<BillLine> lines;
  final double taxableTotal;
  final double gstTotal;
  final double grandTotal;
  final double paidAmount;

  double get outstandingAmount {
    final due = grandTotal - paidAmount;
    return due < 0.005 ? 0 : due;
  }

  int get itemCount => lines.fold<int>(0, (sum, line) => sum + line.quantity);

  SaleStatus get status {
    if (outstandingAmount <= 0) {
      return SaleStatus.paid;
    }
    if (paidAmount > 0) {
      return SaleStatus.partial;
    }
    return SaleStatus.unpaid;
  }

  String get statusLabel => switch (status) {
    SaleStatus.paid => 'Paid',
    SaleStatus.partial => 'Partial',
    SaleStatus.unpaid => 'Unpaid',
  };

  Bill copyWith({double? paidAmount}) {
    return Bill(
      id: id,
      invoiceNumber: invoiceNumber,
      customerName: customerName,
      billedAt: billedAt,
      dueDate: dueDate,
      lines: lines,
      taxableTotal: taxableTotal,
      gstTotal: gstTotal,
      grandTotal: grandTotal,
      paidAmount: paidAmount ?? this.paidAmount,
    );
  }

  Sale toSale() => Sale(
    id: id,
    invoiceNumber: invoiceNumber,
    customerName: customerName,
    billedAt: billedAt,
    amount: grandTotal,
    itemCount: itemCount,
    status: status,
    lines: [for (final line in lines) line.toSaleLine()],
  );
}

/// Draft line used when a billing user creates a bill.
class BillDraftLine {
  const BillDraftLine({
    required this.sku,
    required this.quantity,
    required this.rate,
    required this.gstPercent,
  });

  final String sku;
  final int quantity;
  final double rate;
  final double gstPercent;
}

/// Product a billing user can add to a bill.
class BillCatalogItem {
  const BillCatalogItem({
    required this.sku,
    required this.productName,
    required this.unit,
    required this.defaultRate,
    required this.gstPercent,
    required this.quantityOnHand,
  });

  final String sku;
  final String productName;
  final String unit;
  final double defaultRate;
  final double gstPercent;
  final int quantityOnHand;
}

/// Payment recorded against one bill. The same record appears in collections.
class BillPayment {
  const BillPayment({
    required this.id,
    required this.billId,
    required this.invoiceNumber,
    required this.customerName,
    required this.amount,
    required this.paidAt,
    required this.method,
    this.reference,
  });

  final String id;
  final String billId;
  final String invoiceNumber;
  final String customerName;
  final double amount;
  final DateTime paidAt;
  final CollectionMethod method;
  final String? reference;

  String get methodLabel => switch (method) {
    CollectionMethod.cash => 'Cash',
    CollectionMethod.upi => 'UPI',
    CollectionMethod.cheque => 'Cheque',
    CollectionMethod.bankTransfer => 'Bank transfer',
  };

  Collection toCollection() => Collection(
    id: id,
    customerName: customerName,
    amount: amount,
    collectedAt: paidAt,
    method: method,
    reference: reference,
    billId: billId,
    invoiceNumber: invoiceNumber,
  );
}
