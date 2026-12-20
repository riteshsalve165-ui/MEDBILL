import 'package:material_ui/material_ui.dart';
import 'package:medbill_core/medbill_core.dart';

import '../theme.dart';
import '../widgets/status_chip.dart';
import 'bill_detail_screen.dart';

class OutstandingScreen extends StatefulWidget {
  const OutstandingScreen({
    super.key,
    required this.repository,
    required this.now,
    required this.onChanged,
  });

  final MedbillRepository repository;
  final DateTime Function() now;
  final VoidCallback onChanged;

  @override
  State<OutstandingScreen> createState() => _OutstandingScreenState();
}

class _OutstandingScreenState extends State<OutstandingScreen> {
  late Future<List<Bill>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.repository.listBills();
  }

  Future<void> _reload() async {
    final next = widget.repository.listBills();
    setState(() {
      _future = next;
    });
    await next;
  }

  Future<void> _openBill(Bill bill) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => BillDetailScreen(
          billId: bill.id,
          repository: widget.repository,
          now: widget.now,
        ),
      ),
    );
    if (changed == true) {
      widget.onChanged();
      await _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Outstanding')),
      body: FutureBuilder<List<Bill>>(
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
          final today = widget.now();
          final bills =
              snapshot.data!
                  .where((bill) => bill.outstandingAmount > 0)
                  .toList()
                ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
          final total = bills.fold<double>(
            0,
            (sum, bill) => sum + bill.outstandingAmount,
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
                          'Amount still due',
                          style: TextStyle(color: MedbillTheme.muted),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          formatInr(total),
                          key: const Key('outstandingTotal'),
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: MedbillTheme.ink,
                          ),
                        ),
                        Text(
                          '${bills.length} unpaid or partly paid bills',
                          style: const TextStyle(color: MedbillTheme.muted),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (bills.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Every bill is fully paid.'),
                    ),
                  )
                else
                  ...bills.map((bill) {
                    final overdue = DateTime(today.year, today.month, today.day)
                        .isAfter(
                          DateTime(
                            bill.dueDate.year,
                            bill.dueDate.month,
                            bill.dueDate.day,
                          ),
                        );
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: InkWell(
                          key: Key('outstanding-${bill.invoiceNumber}'),
                          onTap: () => _openBill(bill),
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        bill.customerName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        '${bill.invoiceNumber} · due ${formatDayMonth(bill.dueDate)}',
                                        style: const TextStyle(
                                          color: MedbillTheme.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      formatInr(bill.outstandingAmount),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    StatusChip(
                                      label: overdue
                                          ? 'Overdue'
                                          : bill.statusLabel,
                                      color: overdue
                                          ? MedbillTheme.danger
                                          : MedbillTheme.warning,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }
}
