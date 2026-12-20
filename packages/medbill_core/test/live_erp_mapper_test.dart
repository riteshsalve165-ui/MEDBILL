import 'package:medbill_core/medbill_core.dart';
import 'package:test/test.dart';

void main() {
  test('maps nested login tokens and common stock aliases', () {
    expect(
      readSessionToken({
        'data': {'token': 'abc'},
      }),
      'abc',
    );
    final stock = mapStock({
      'items': [
        {'item_code': 'ORS-21', 'item_name': 'ORS sachets', 'stock': 12},
      ],
    });
    expect(stock.single.item.sku, 'ORS-21');
    expect(stock.single.item.quantity, 12);
  });

  test('maps sales and outstanding rows from party fields', () {
    final sales = mapSales([
      {
        'bill_no': 'INV-9',
        'party_name': 'Sunrise',
        'net': '8650',
        'status': 'partial',
      },
    ]);
    expect(sales.single.invoiceNumber, 'INV-9');
    expect(sales.single.status, SaleStatus.partial);
    final dues = mapOutstanding({
      'dues': [
        {'name': 'Sunrise', 'invoice': 'INV-9', 'balance': 3650},
      ],
    });
    expect(dues.single.amountDue, 3650);
  });
}
