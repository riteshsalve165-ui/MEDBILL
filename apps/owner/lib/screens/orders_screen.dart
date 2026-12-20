import 'package:material_ui/material_ui.dart';
import 'package:medbill_core/medbill_core.dart';

import '../theme.dart';
import '../widgets/status_chip.dart';
import 'purchase_order_detail_screen.dart';
import 'purchase_order_form_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key, required this.repository, required this.now});

  final MedbillRepository repository;
  final DateTime Function() now;

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late Future<_OrdersView> _future;
  String? _supplier;
  bool _creatingAuto = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_OrdersView> _load() async {
    final shortages = await widget.repository.shortageReport();
    final sudden = await widget.repository.suddenSales();
    final suggestions = await widget.repository.suggestPurchaseOrder();
    final orders = await widget.repository.listPurchaseOrders();
    final suppliers = await widget.repository.listSuppliers();
    _supplier ??= suppliers.isEmpty ? null : suppliers.first;
    return _OrdersView(
      shortages: shortages,
      suddenSales: sudden,
      suggestions: suggestions,
      orders: orders,
      suppliers: suppliers,
    );
  }

  Future<void> _reload() async {
    final next = _load();
    setState(() {
      _future = next;
    });
    await next;
  }

  Future<void> _createAutoOrder() async {
    final supplier = _supplier;
    if (supplier == null) {
      return;
    }
    setState(() => _creatingAuto = true);
    try {
      final order = await widget.repository.createAutoPurchaseOrder(
        supplierName: supplier,
      );
      if (!mounted) {
        return;
      }
      await _reload();
      if (!mounted) {
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PurchaseOrderDetailScreen(order: order),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _creatingAuto = false);
      }
    }
  }

  Future<void> _openManualForm() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PurchaseOrderFormScreen(repository: widget.repository),
      ),
    );
    if (created == true && mounted) {
      await _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: FutureBuilder<_OrdersView>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || snapshot.data == null) {
            return Center(
              child: FilledButton(
                onPressed: _reload,
                child: const Text('Try again'),
              ),
            );
          }
          final data = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                const Text(
                  'Purchasing',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: MedbillTheme.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.repository.supportsErpWrites
                      ? 'Shortage, sudden sales, and purchase orders from current stock and sales.'
                      : 'Live stock and sales view. Purchase Order save is not in the mobile API yet, so orders are not saved to ERP.',
                  style: const TextStyle(color: MedbillTheme.muted),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Shortage report',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: MedbillTheme.ink,
                  ),
                ),
                const SizedBox(height: 8),
                if (data.shortages.isEmpty)
                  const _EmptyCard('No short or below-reorder items.')
                else
                  ...data.shortages.map(_ShortageTile.new),
                const SizedBox(height: 16),
                const Text(
                  'Sudden sales',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: MedbillTheme.ink,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Today sold at least twice the previous 6-day daily average.',
                  style: TextStyle(color: MedbillTheme.muted, fontSize: 13),
                ),
                const SizedBox(height: 8),
                if (data.suddenSales.isEmpty)
                  const _EmptyCard('No sudden sales today.')
                else
                  ...data.suddenSales.map(_SuddenSaleTile.new),
                const SizedBox(height: 16),
                const Text(
                  'Suggested purchase order',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: MedbillTheme.ink,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Suggested qty = sold in last 7 days + reorder level − on hand.',
                  style: TextStyle(color: MedbillTheme.muted, fontSize: 13),
                ),
                const SizedBox(height: 8),
                if (data.suggestions.isEmpty)
                  const _EmptyCard('No items need ordering right now.')
                else
                  ...data.suggestions.map(_SuggestionTile.new),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: const Key('autoSupplierField'),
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
                const SizedBox(height: 12),
                if (!widget.repository.supportsErpWrites) ...[
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(14),
                      child: Text(
                        LiveErpConfig.savePurchaseOrderUnavailable,
                        key: Key('poSaveUnavailable'),
                        style: TextStyle(
                          color: MedbillTheme.warning,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                FilledButton(
                  key: const Key('createAutoPoButton'),
                  onPressed:
                      !widget.repository.supportsErpWrites ||
                          data.suggestions.isEmpty ||
                          _creatingAuto
                      ? null
                      : _createAutoOrder,
                  child: Text(
                    _creatingAuto ? 'Creating…' : 'Create auto purchase order',
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  key: const Key('createManualPoButton'),
                  onPressed: widget.repository.supportsErpWrites
                      ? _openManualForm
                      : null,
                  child: const Text('New purchase order'),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Purchase orders',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: MedbillTheme.ink,
                  ),
                ),
                const SizedBox(height: 8),
                if (data.orders.isEmpty)
                  const _EmptyCard('No purchase orders yet.')
                else
                  ...data.orders.map(
                    (order) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          title: Text(order.poNumber),
                          subtitle: Text(
                            '${order.supplierName} · ${order.lines.length == 1 ? '1 item' : '${order.lines.length} items'} · ${formatRelativeDay(order.createdAt, widget.now())}',
                          ),
                          trailing: StatusChip(
                            label: order.sourceLabel,
                            color: order.source == PurchaseOrderSource.auto
                                ? MedbillTheme.teal
                                : MedbillTheme.tealDark,
                          ),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    PurchaseOrderDetailScreen(order: order),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ShortageTile extends StatelessWidget {
  const _ShortageTile(this.item);

  final ShortageItem item;

  @override
  Widget build(BuildContext context) {
    final color = item.kind == ShortageKind.short
        ? MedbillTheme.danger
        : MedbillTheme.warning;
    return Padding(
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
                      item.item.productName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  StatusChip(label: item.kindLabel, color: color),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${item.item.quantity} ${item.item.unit} on hand · reorder ${item.item.reorderLevel}',
                style: const TextStyle(color: MedbillTheme.muted),
              ),
              Text(
                'Sold ${item.soldLast7Days} in last 7 days · shortfall ${item.shortfall}',
                style: const TextStyle(color: MedbillTheme.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SuddenSaleTile extends StatelessWidget {
  const _SuddenSaleTile(this.sale);

  final SuddenSale sale;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          title: Text(sale.item.productName),
          subtitle: Text(
            'Today ${sale.todayQuantity} ${sale.item.unit} · previous avg ${sale.previousDailyAverage.toStringAsFixed(1)}\n${sale.jumpLabel}',
          ),
          isThreeLine: true,
          trailing: const StatusChip(
            label: 'Sudden',
            color: MedbillTheme.danger,
          ),
        ),
      ),
    );
  }
}

class _SuggestionTile extends StatelessWidget {
  const _SuggestionTile(this.suggestion);

  final ReorderSuggestion suggestion;

  @override
  Widget build(BuildContext context) {
    final item = suggestion.item;
    return Padding(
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
                      item.productName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    'Order ${suggestion.suggestedQuantity}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: MedbillTheme.tealDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Sold ${suggestion.soldLast7Days} ${item.unit} in 7 days · on hand ${item.quantity}',
                style: const TextStyle(color: MedbillTheme.muted),
              ),
              Text(
                'Reorder ${item.reorderLevel}',
                style: const TextStyle(color: MedbillTheme.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(text, style: const TextStyle(color: MedbillTheme.muted)),
      ),
    );
  }
}

class _OrdersView {
  const _OrdersView({
    required this.shortages,
    required this.suddenSales,
    required this.suggestions,
    required this.orders,
    required this.suppliers,
  });

  final List<ShortageItem> shortages;
  final List<SuddenSale> suddenSales;
  final List<ReorderSuggestion> suggestions;
  final List<PurchaseOrder> orders;
  final List<String> suppliers;
}
