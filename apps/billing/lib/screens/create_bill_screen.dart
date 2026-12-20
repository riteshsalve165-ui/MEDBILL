import 'package:material_ui/material_ui.dart';
import 'package:medbill_core/medbill_core.dart';

import '../theme.dart';
import 'bill_detail_screen.dart';

class CreateBillScreen extends StatefulWidget {
  const CreateBillScreen({
    super.key,
    required this.repository,
    required this.now,
  });

  final MedbillRepository repository;
  final DateTime Function() now;

  @override
  State<CreateBillScreen> createState() => _CreateBillScreenState();
}

class _DraftLine {
  _DraftLine({
    required this.sku,
    required this.quantity,
    required this.rate,
    required this.gstPercent,
  });

  String sku;
  int quantity;
  double rate;
  double gstPercent;
}

class _CreateBillScreenState extends State<CreateBillScreen> {
  late Future<_CreateBillData> _future;
  final _customer = TextEditingController();
  final List<_DraftLine> _lines = [];
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _customer.dispose();
    super.dispose();
  }

  Future<_CreateBillData> _load() async {
    final customers = await widget.repository.listCustomers();
    final catalog = await widget.repository.listBillCatalog();
    if (_customer.text.isEmpty && customers.isNotEmpty) {
      _customer.text = customers.first;
    }
    if (_lines.isEmpty && catalog.isNotEmpty) {
      final item = catalog.first;
      _lines.add(
        _DraftLine(
          sku: item.sku,
          quantity: 1,
          rate: item.defaultRate,
          gstPercent: item.gstPercent,
        ),
      );
    }
    return _CreateBillData(customers: customers, catalog: catalog);
  }

  BillCatalogItem _itemFor(List<BillCatalogItem> catalog, String sku) {
    return catalog.firstWhere((item) => item.sku == sku);
  }

  BillTotals get _totals {
    return sumLineAmounts([
      for (final line in _lines)
        computeLineAmounts(
          quantity: line.quantity,
          rate: line.rate,
          gstPercent: line.gstPercent,
        ),
    ]);
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final bill = await widget.repository.createBill(
        customerName: _customer.text,
        lines: [
          for (final line in _lines)
            BillDraftLine(
              sku: line.sku,
              quantity: line.quantity,
              rate: line.rate,
              gstPercent: line.gstPercent,
            ),
        ],
      );
      if (!mounted) {
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => BillDetailScreen(
            billId: bill.id,
            repository: widget.repository,
            now: widget.now,
          ),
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
      appBar: AppBar(title: const Text('New bill')),
      body: FutureBuilder<_CreateBillData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || snapshot.data == null) {
            return const Center(child: Text('Could not load billing items.'));
          }
          final data = snapshot.data!;
          final totals = _totals;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              DropdownButtonFormField<String>(
                key: const Key('customerPicker'),
                initialValue: data.customers.contains(_customer.text)
                    ? _customer.text
                    : null,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Existing customer',
                ),
                items: [
                  for (final customer in data.customers)
                    DropdownMenuItem(
                      value: customer,
                      child: Text(customer, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _customer.text = value);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('customerField'),
                controller: _customer,
                decoration: const InputDecoration(labelText: 'Customer name'),
              ),
              const SizedBox(height: 16),
              const Text(
                'Item lines',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: MedbillTheme.ink,
                ),
              ),
              const SizedBox(height: 8),
              ..._lines.asMap().entries.map((entry) {
                final index = entry.key;
                final line = entry.value;
                final amounts = computeLineAmounts(
                  quantity: line.quantity,
                  rate: line.rate,
                  gstPercent: line.gstPercent,
                );
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                      child: Column(
                        children: [
                          DropdownButtonFormField<String>(
                            key: Key('lineSku-$index'),
                            initialValue: line.sku,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Item',
                            ),
                            items: [
                              for (final item in data.catalog)
                                DropdownMenuItem(
                                  value: item.sku,
                                  child: Text(
                                    item.productName,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (value) {
                              if (value == null) {
                                return;
                              }
                              final item = _itemFor(data.catalog, value);
                              setState(() {
                                line.sku = item.sku;
                                line.rate = item.defaultRate;
                                line.gstPercent = item.gstPercent;
                              });
                            },
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  key: Key('lineQty-$index'),
                                  initialValue: '${line.quantity}',
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'Qty',
                                  ),
                                  onChanged: (value) {
                                    final parsed = int.tryParse(value);
                                    if (parsed != null && parsed > 0) {
                                      setState(() => line.quantity = parsed);
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextFormField(
                                  key: Key('lineRate-$index'),
                                  initialValue: line.rate.toStringAsFixed(2),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: const InputDecoration(
                                    labelText: 'Rate',
                                  ),
                                  onChanged: (value) {
                                    final parsed = double.tryParse(value);
                                    if (parsed != null && parsed > 0) {
                                      setState(() => line.rate = parsed);
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextFormField(
                                  key: Key('lineGst-$index'),
                                  initialValue: line.gstPercent.toStringAsFixed(
                                    0,
                                  ),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: const InputDecoration(
                                    labelText: 'GST %',
                                  ),
                                  onChanged: (value) {
                                    final parsed = double.tryParse(value);
                                    if (parsed != null && parsed >= 0) {
                                      setState(() => line.gstPercent = parsed);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              'Line total ${formatInr(amounts.lineTotal, showPaise: true)} · GST ${formatInr(amounts.gstAmount, showPaise: true)}',
                              style: const TextStyle(
                                color: MedbillTheme.muted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (_lines.length > 1)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                onPressed: () =>
                                    setState(() => _lines.removeAt(index)),
                                child: const Text('Remove line'),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              OutlinedButton.icon(
                key: const Key('addItemButton'),
                onPressed: data.catalog.isEmpty
                    ? null
                    : () {
                        final item = data.catalog.first;
                        setState(() {
                          _lines.add(
                            _DraftLine(
                              sku: item.sku,
                              quantity: 1,
                              rate: item.defaultRate,
                              gstPercent: item.gstPercent,
                            ),
                          );
                        });
                      },
                icon: const Icon(Icons.add),
                label: const Text('Add item'),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _TotalRow(
                        label: 'Taxable value',
                        value: formatInr(totals.taxableTotal, showPaise: true),
                      ),
                      _TotalRow(
                        label: 'GST',
                        value: formatInr(totals.gstTotal, showPaise: true),
                      ),
                      _TotalRow(
                        label: 'Bill total',
                        value: formatInr(totals.grandTotal, showPaise: true),
                        emphasize: true,
                        valueKey: const Key('draftBillTotal'),
                      ),
                    ],
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  key: const Key('billError'),
                  style: const TextStyle(
                    color: MedbillTheme.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (!widget.repository.supportsErpWrites) ...[
                const Text(
                  LiveErpConfig.saveBillUnavailable,
                  key: Key('saveBillUnavailable'),
                  style: TextStyle(
                    color: MedbillTheme.warning,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              FilledButton(
                key: const Key('saveBillButton'),
                onPressed: _saving || !widget.repository.supportsErpWrites
                    ? null
                    : _save,
                child: Text(_saving ? 'Saving…' : 'Save bill'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.label,
    required this.value,
    this.emphasize = false,
    this.valueKey,
  });

  final String label;
  final String value;
  final bool emphasize;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            value,
            key: valueKey,
            style: TextStyle(
              fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _CreateBillData {
  const _CreateBillData({required this.customers, required this.catalog});

  final List<String> customers;
  final List<BillCatalogItem> catalog;
}
