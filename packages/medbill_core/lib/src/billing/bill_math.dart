/// Money rounding and GST totals for MedBill invoices.
double roundMoney(num value) => (value * 100).round() / 100;

class LineAmounts {
  const LineAmounts({
    required this.taxableAmount,
    required this.gstAmount,
    required this.lineTotal,
  });

  final double taxableAmount;
  final double gstAmount;
  final double lineTotal;
}

/// Computes taxable value, GST, and line total from quantity, rate, and GST %.
LineAmounts computeLineAmounts({
  required int quantity,
  required double rate,
  required double gstPercent,
}) {
  final taxableAmount = roundMoney(quantity * rate);
  final gstAmount = roundMoney(taxableAmount * gstPercent / 100);
  return LineAmounts(
    taxableAmount: taxableAmount,
    gstAmount: gstAmount,
    lineTotal: roundMoney(taxableAmount + gstAmount),
  );
}

class BillTotals {
  const BillTotals({
    required this.taxableTotal,
    required this.gstTotal,
    required this.grandTotal,
  });

  final double taxableTotal;
  final double gstTotal;
  final double grandTotal;
}

BillTotals sumLineAmounts(Iterable<LineAmounts> lines) {
  var taxable = 0.0;
  var gst = 0.0;
  var grand = 0.0;
  for (final line in lines) {
    taxable += line.taxableAmount;
    gst += line.gstAmount;
    grand += line.lineTotal;
  }
  return BillTotals(
    taxableTotal: roundMoney(taxable),
    gstTotal: roundMoney(gst),
    grandTotal: roundMoney(grand),
  );
}
