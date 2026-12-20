/// Formats an amount in Indian rupees with lakh/crore grouping.
String formatInr(num amount, {bool showPaise = false}) {
  final negative = amount < 0;
  final absolute = amount.abs();
  final whole = absolute.truncate();
  final paise = ((absolute - whole) * 100).round().clamp(0, 99);
  final grouped = _groupIndian(whole);
  final buffer = StringBuffer(negative ? '-₹' : '₹');
  buffer.write(grouped);
  if (showPaise || paise != 0) {
    buffer.write('.');
    buffer.write(paise.toString().padLeft(2, '0'));
  }
  return buffer.toString();
}

String _groupIndian(int value) {
  final digits = value.toString();
  if (digits.length <= 3) {
    return digits;
  }
  final lastThree = digits.substring(digits.length - 3);
  var rest = digits.substring(0, digits.length - 3);
  final parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) {
    parts.insert(0, rest);
  }
  return '${parts.join(',')},$lastThree';
}
