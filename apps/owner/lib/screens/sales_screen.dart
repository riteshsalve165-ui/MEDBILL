import 'package:material_ui/material_ui.dart';
import 'package:medbill_core/medbill_core.dart';

import '../theme.dart';
import '../widgets/status_chip.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key, required this.repository, required this.now});

  final MedbillRepository repository;
  final DateTime Function() now;

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  late Future<List<Sale>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.repository.listSales();
  }

  Future<void> _reload() async {
    final next = widget.repository.listSales();
    setState(() {
      _future = next;
    });
    await next;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sales')),
      body: FutureBuilder<List<Sale>>(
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
          final sales = snapshot.data!;
          final today = widget.now();
          final todaySales = sales
              .where((sale) => isSameDay(sale.billedAt, today))
              .toList();
          final todayTotal = todaySales.fold<double>(
            0,
            (sum, sale) => sum + sale.amount,
          );

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Today's sales",
                          style: TextStyle(color: MedbillTheme.muted),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          formatInr(todayTotal),
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: MedbillTheme.ink,
                          ),
                        ),
                        Text(
                          '${todaySales.length} bills posted today',
                          style: const TextStyle(color: MedbillTheme.muted),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Recent bills',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: MedbillTheme.ink,
                  ),
                ),
                const SizedBox(height: 8),
                if (sales.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No sales recorded yet.'),
                    ),
                  )
                else
                  ...sales.map(
                    (sale) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          title: Text(sale.customerName),
                          subtitle: Text(
                            '${sale.invoiceNumber} · ${sale.itemCount} items\n${formatRelativeDay(sale.billedAt, today)}',
                          ),
                          isThreeLine: true,
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                formatInr(sale.amount),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              StatusChip.sale(sale.statusLabel),
                            ],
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
