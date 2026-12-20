import 'package:material_ui/material_ui.dart';
import 'package:medbill_core/medbill_core.dart';

import '../theme.dart';
import 'purchase_order_detail_screen.dart';

class PurchaseOrderFormScreen extends StatefulWidget {
  const PurchaseOrderFormScreen({super.key, required this.repository});

  final MedbillRepository repository;

  @override
  State<PurchaseOrderFormScreen> createState() =>
      _PurchaseOrderFormScreenState();
}

class _PurchaseOrderFormScreenState extends State<PurchaseOrderFormScreen> {
  late Future<_FormData> _future;
  String? _supplier;
  final Map<String, int> _quantities = {};
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_FormData> _load() async {
    final stock = await widget.repository.listStock();
    final suppliers = await widget.repository.listSuppliers();
    _supplier ??= suppliers.isEmpty ? null : suppliers.first;
    for (final item in stock) {
      _quantities.putIfAbsent(item.sku, () => 0);
    }
    return _FormData(stock: stock, suppliers: suppliers);
  }

  Future<void> _save() async {
    final supplier = _supplier;
    if (supplier == null) {
      setState(() => _error = 'Choose a supplier.');
      return;
    }
    final lines = [
      for (final entry in _quantities.entries)
        if (entry.value > 0)
          PurchaseOrderDraftLine(sku: entry.key, quantity: entry.value),
    ];
    if (lines.isEmpty) {
      setState(() => _error = 'Add at least one item.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final order = await widget.repository.createPurchaseOrder(
        supplierName: supplier,
        lines: lines,
      );
      if (!mounted) {
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PurchaseOrderDetailScreen(order: order),
        ),
      );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _error = error.toString());
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New purchase order')),
      body: FutureBuilder<_FormData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || snapshot.data == null) {
            return const Center(child: Text('Could not load stock.'));
          }
          final data = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              DropdownButtonFormField<String>(
                key: const Key('manualSupplierField'),
                initialValue: _supplier,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Supplier'),
                items: [
                  for (final supplier in data.suppliers)
                    DropdownMenuItem(
                      value: supplier,
                      child: Text(supplier, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (value) => setState(() => _supplier = value),
              ),
              const SizedBox(height: 16),
              const Text(
                'Items',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: MedbillTheme.ink,
                ),
              ),
              const SizedBox(height: 8),
              ...data.stock.map((item) {
                final qty = _quantities[item.sku] ?? 0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.productName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  'On hand ${item.quantity} ${item.unit} · reorder ${item.reorderLevel}',
                                  style: const TextStyle(
                                    color: MedbillTheme.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Decrease ${item.productName}',
                            onPressed: qty == 0
                                ? null
                                : () => setState(
                                    () => _quantities[item.sku] = qty - 1,
                                  ),
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          SizedBox(
                            width: 28,
                            child: Text(
                              '$qty',
                              key: Key('qty-${item.sku}'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            key: Key('increase-${item.sku}'),
                            tooltip: 'Increase ${item.productName}',
                            onPressed: () =>
                                setState(() => _quantities[item.sku] = qty + 1),
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: MedbillTheme.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              if (!widget.repository.supportsErpWrites) ...[
                const Text(
                  LiveErpConfig.savePurchaseOrderUnavailable,
                  key: Key('poSaveUnavailable'),
                  style: TextStyle(
                    color: MedbillTheme.warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              FilledButton(
                key: const Key('saveManualPoButton'),
                onPressed: _saving || !widget.repository.supportsErpWrites
                    ? null
                    : _save,
                child: Text(_saving ? 'Saving…' : 'Submit purchase order'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FormData {
  const _FormData({required this.stock, required this.suppliers});

  final List<StockItem> stock;
  final List<String> suppliers;
}
