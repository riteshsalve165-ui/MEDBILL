/// Suggested purchase quantity for one item.
///
/// Formula:
/// `max(0, soldLast7Days + reorderLevel - quantityOnHand)`
///
/// Last week's sales cover demand. The reorder level is the buffer to keep
/// after those sales. On-hand stock is subtracted. A result of 0 means the
/// item does not need to go on the auto purchase order.
int suggestedOrderQuantity({
  required int quantityOnHand,
  required int reorderLevel,
  required int soldLast7Days,
}) {
  final quantity = soldLast7Days + reorderLevel - quantityOnHand;
  return quantity < 0 ? 0 : quantity;
}

/// An item sold unusually fast today compared with the previous 6 days.
///
/// Today must be at least 4 units. If the earlier daily average is 0, any
/// today quantity of 4 or more counts. Otherwise today must be at least
/// twice that average.
bool isSuddenSale({
  required int todayQuantity,
  required double previousDailyAverage,
}) {
  if (todayQuantity < 4) {
    return false;
  }
  if (previousDailyAverage <= 0) {
    return true;
  }
  return todayQuantity >= previousDailyAverage * 2;
}
