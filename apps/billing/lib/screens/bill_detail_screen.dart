import 'package:material_ui/material_ui.dart';
import 'package:medbill_core/medbill_core.dart';

import '../theme.dart';
import '../widgets/status_chip.dart';
import 'record_payment_screen.dart';

class BillDetailScreen extends StatefulWidget {
  const BillDetailScreen({
    super.key,
    required this.billId,
    required this.repository,
    required this.now,
  });

  final String billId;
  final MedbillRepository repository;
  final DateTime Function() now;

  @override
  State<BillDetailScreen> createState() => _BillDetailScreenState();
}

class _BillDetailScreenState extends State<BillDetailScreen> {
  late Future<_BillDetail> _future;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_BillDetail> _load() async {
    final bill = await widget.repository.getBill(widget.billId);
    final payments = await widget.repository.listBillPayments(widget.billId);
    return _BillDetail(bill: bill, payments: payments);
  }

  Future<void> _reload() async {
    final next = _load();
    setState(() {
      _future = next;
    });
    await next;
  }

  Future<void> _recordPayment(Bill bill) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            RecordPaymentScreen(bill: bill, repository: widget.repository),
      ),
    );
    if (saved == true) {
      _changed = true;
      await _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.of(context).pop(_changed);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Bill detail'),
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.of(context).pop(_changed),
          ),
        ),
        body: FutureBuilder<_BillDetail>(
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
            final bill = snapshot.data!.bill;
            final payments = snapshot.data!.payments;
            final today = widget.now();
            return ListView(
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
                                bill.invoiceNumber,
                                key: const Key('billInvoiceNumber'),
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: MedbillTheme.ink,
                                ),
                              ),
                            ),
                            StatusChip.bill(bill.statusLabel),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          bill.customerName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: MedbillTheme.ink,
                          ),
                        ),
                        Text(
                          formatRelativeDay(bill.billedAt, today),
                          style: const TextStyle(color: MedbillTheme.muted),
                        ),
                        Text(
                          'Due ${formatDayMonth(bill.dueDate)}',
                          style: const TextStyle(color: MedbillTheme.muted),
                        ),
                      ],
                    ),
                  ),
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
                ...bill.lines.map(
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
                                  formatInr(line.lineTotal, showPaise: true),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${line.quantity} ${line.unit} · rate ${formatInr(line.rate, showPaise: true)}',
                              style: const TextStyle(color: MedbillTheme.muted),
                            ),
                            Text(
                              'Taxable ${formatInr(line.taxableAmount, showPaise: true)} · GST ${line.gstPercent.toStringAsFixed(0)}% · ${formatInr(line.gstAmount, showPaise: true)}',
                              style: const TextStyle(color: MedbillTheme.muted),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _TotalRow(
                          label: 'Taxable value',
                          value: formatInr(bill.taxableTotal, showPaise: true),
                        ),
                        _TotalRow(
                          label: 'GST',
                          value: formatInr(bill.gstTotal, showPaise: true),
                        ),
                        _TotalRow(
                          label: 'Bill total',
                          value: formatInr(bill.grandTotal, showPaise: true),
                          emphasize: true,
                        ),
                        _TotalRow(
                          label: 'Paid',
                          value: formatInr(bill.paidAmount, showPaise: true),
                        ),
                        _TotalRow(
                          label: 'Outstanding',
                          value: formatInr(
                            bill.outstandingAmount,
                            showPaise: true,
                          ),
                          emphasize: true,
                          valueKey: const Key('billOutstanding'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Payments',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: MedbillTheme.ink,
                  ),
                ),
                const SizedBox(height: 8),
                if (payments.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No payment recorded yet.'),
                    ),
                  )
                else
                  ...payments.map(
                    (payment) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          title: Text(payment.methodLabel),
                          subtitle: Text(
                            '${payment.reference ?? 'No reference'}\n${formatRelativeDay(payment.paidAt, today)}',
                          ),
                          isThreeLine: true,
                          trailing: Text(
                            formatInr(payment.amount),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: MedbillTheme.success,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (bill.outstandingAmount > 0) ...[
                  const SizedBox(height: 16),
                  if (!widget.repository.supportsErpWrites) ...[
                    const Text(
                      LiveErpConfig.savePaymentUnavailable,
                      key: Key('paymentSaveUnavailable'),
                      style: TextStyle(
                        color: MedbillTheme.warning,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  FilledButton(
                    key: const Key('recordPaymentButton'),
                    onPressed: widget.repository.supportsErpWrites
                        ? () => _recordPayment(bill)
                        : null,
                    child: const Text('Record payment'),
                  ),
                ],
              ],
            );
          },
        ),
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
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: emphasize ? MedbillTheme.ink : MedbillTheme.muted,
                fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          Text(
            value,
            key: valueKey,
            style: TextStyle(
              fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
              color: MedbillTheme.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _BillDetail {
  const _BillDetail({required this.bill, required this.payments});

  final Bill bill;
  final List<BillPayment> payments;
}
