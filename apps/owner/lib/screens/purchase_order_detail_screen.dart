import 'package:material_ui/material_ui.dart';
import 'package:medbill_core/medbill_core.dart';

import '../theme.dart';
import '../widgets/status_chip.dart';

class PurchaseOrderDetailScreen extends StatelessWidget {
  const PurchaseOrderDetailScreen({super.key, required this.order});

  final PurchaseOrder order;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(order.poNumber),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          order.supplierName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: MedbillTheme.ink,
                          ),
                        ),
                      ),
                      StatusChip(
                        label: order.sourceLabel,
                        color: MedbillTheme.teal,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${order.statusLabel} · ${_countLabel(order.lines.length, 'item')} · ${_countLabel(order.totalQuantity, 'unit')}',
                    style: const TextStyle(color: MedbillTheme.muted),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Order lines',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: MedbillTheme.ink,
            ),
          ),
          const SizedBox(height: 8),
          ...order.lines.map(
            (line) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              line.productName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            '${line.quantity} ${_unitLabel(line.unit, line.quantity)}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        line.soldLast7Days == null
                            ? line.sku
                            : 'Sold ${line.soldLast7Days} in 7 days · on hand ${line.quantityOnHand}',
                        style: const TextStyle(color: MedbillTheme.muted),
                      ),
                      if (line.reorderLevel != null)
                        Text(
                          'Reorder ${line.reorderLevel}',
                          style: const TextStyle(color: MedbillTheme.muted),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _countLabel(int count, String noun) =>
    count == 1 ? '1 $noun' : '$count ${noun}s';

String _unitLabel(String unit, int quantity) {
  if (quantity != 1) {
    return unit;
  }
  return switch (unit) {
    'boxes' => 'box',
    'strips' => 'strip',
    'sachets' => 'sachet',
    'pens' => 'pen',
    'bottles' => 'bottle',
    _ => unit,
  };
}
