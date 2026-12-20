class Receivable {
  const Receivable({
    required this.id,
    required this.customerName,
    required this.invoiceNumber,
    required this.amountDue,
    required this.dueDate,
  });

  final String id;
  final String customerName;
  final String invoiceNumber;
  final double amountDue;
  final DateTime dueDate;

  int daysOverdueOn(DateTime day) {
    final today = DateTime(day.year, day.month, day.day);
    final due = DateTime(dueDate.year, dueDate.month, dueDate.day);
    return today.difference(due).inDays;
  }

  bool isOverdueOn(DateTime day) => daysOverdueOn(day) > 0;
}
