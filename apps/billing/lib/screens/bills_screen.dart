import 'package:material_ui/material_ui.dart';
import 'package:medbill_core/medbill_core.dart';

import '../theme.dart';
import '../widgets/status_chip.dart';
import 'bill_detail_screen.dart';

class BillsScreen extends StatefulWidget {
  const BillsScreen({
    super.key,
    required this.session,
    required this.repository,
    required this.now,
    required this.onSignedOut,
    required this.onCreateBill,
    required this.onChanged,
  });

  final BillingSession session;
  final MedbillRepository repository;
  final DateTime Function() now;
  final VoidCallback onSignedOut;
  final VoidCallback onCreateBill;
  final VoidCallback onChanged;

  @override
  State<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends State<BillsScreen> {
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
      appBar: AppBar(
        title: const Text('Bills'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: widget.onSignedOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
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
          final bills = snapshot.data!;
          final today = widget.now();
          final todayBills = bills
              .where((bill) => isSameDay(bill.billedAt, today))
              .toList();
          final todayTotal = todayBills.fold<double>(
            0,
            (sum, bill) => sum + bill.grandTotal,
          );
          final outstanding = bills.fold<double>(
            0,
            (sum, bill) => sum + bill.outstandingAmount,
          );

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                Text(
                  widget.session.businessName,
                  style: const TextStyle(color: MedbillTheme.muted),
                ),
                const SizedBox(height: 4),
                Text(
                  'Hello, ${widget.session.displayName}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: MedbillTheme.ink,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _SummaryCard(
                        label: "Today's bills",
                        value: formatInr(todayTotal),
                        caption: '${todayBills.length} invoices today',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SummaryCard(
                        label: 'Amount due',
                        value: formatInr(outstanding),
                        caption: 'Unpaid and partial bills',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'All bills',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: MedbillTheme.ink,
                  ),
                ),
                const SizedBox(height: 8),
                if (bills.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No bills yet. Create the first invoice.'),
                    ),
                  )
                else
                  ...bills.map(
                    (bill) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: InkWell(
                          key: Key('bill-${bill.invoiceNumber}'),
                          onTap: () => _openBill(bill),
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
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
                                      const SizedBox(height: 4),
                                      Text(
                                        '${bill.invoiceNumber} · ${bill.itemCount} items',
                                        style: const TextStyle(
                                          color: MedbillTheme.muted,
                                        ),
                                      ),
                                      Text(
                                        formatRelativeDay(bill.billedAt, today),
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
                                      formatInr(bill.grandTotal),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    StatusChip.bill(bill.statusLabel),
                                    if (bill.outstandingAmount > 0) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        'Due ${formatInr(bill.outstandingAmount)}',
                                        style: const TextStyle(
                                          color: MedbillTheme.danger,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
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

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.caption,
  });

  final String label;
  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: MedbillTheme.muted)),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: MedbillTheme.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              caption,
              style: const TextStyle(color: MedbillTheme.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
