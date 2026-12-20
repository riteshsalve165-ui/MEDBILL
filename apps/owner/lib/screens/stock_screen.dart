import 'package:material_ui/material_ui.dart';
import 'package:medbill_core/medbill_core.dart';

import '../theme.dart';
import '../widgets/status_chip.dart';

class StockScreen extends StatefulWidget {
  const StockScreen({super.key, required this.repository});

  final MedbillRepository repository;

  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  late Future<_StockView> _future;
  final _query = TextEditingController();

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<_StockView> _load() async {
    final alerts = await widget.repository.listStockAlerts();
    final stock = await widget.repository.listStock(query: _query.text);
    return _StockView(alerts: alerts, stock: stock);
  }

  Future<void> _reload() async {
    final next = _load();
    setState(() {
      _future = next;
    });
    await next;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Stock')),
      body: FutureBuilder<_StockView>(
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
                Text(
                  '${data.alerts.length} alerts',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: MedbillTheme.ink,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Low stock, near-expiry, and expired batches. Open Orders for the shortage report.',
                  style: TextStyle(color: MedbillTheme.muted),
                ),
                const SizedBox(height: 12),
                if (data.alerts.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No stock alerts right now.'),
                    ),
                  )
                else
                  ...data.alerts.map((alert) {
                    final color = switch (alert.kind) {
                      StockAlertKind.expired => MedbillTheme.danger,
                      StockAlertKind.nearExpiry => MedbillTheme.warning,
                      StockAlertKind.lowStock => MedbillTheme.tealDark,
                    };
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          title: Text(alert.item.productName),
                          subtitle: Text(
                            '${alert.item.sku} · ${alert.detail}\nExpires ${formatDayMonth(alert.item.expiresOn)} ${alert.item.expiresOn.year}',
                          ),
                          isThreeLine: true,
                          trailing: StatusChip(
                            label: alert.kindLabel,
                            color: color,
                          ),
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 16),
                const Text(
                  'Current stock',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: MedbillTheme.ink,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const Key('stockSearchField'),
                  controller: _query,
                  textInputAction: TextInputAction.search,
                  decoration: const InputDecoration(
                    labelText: 'Search stock',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onSubmitted: (_) => _reload(),
                ),
                const SizedBox(height: 8),
                ...data.stock.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        title: Text(item.productName),
                        subtitle: Text(
                          'Batch ${item.batchNumber} · reorder at ${item.reorderLevel} ${item.unit}',
                        ),
                        trailing: Text(
                          '${item.quantity} ${item.unit}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: item.isLowStock
                                ? MedbillTheme.danger
                                : MedbillTheme.ink,
                          ),
                        ),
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

class _StockView {
  const _StockView({required this.alerts, required this.stock});

  final List<StockAlert> alerts;
  final List<StockItem> stock;
}
