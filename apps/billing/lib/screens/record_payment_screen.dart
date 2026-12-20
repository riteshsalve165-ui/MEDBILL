import 'package:material_ui/material_ui.dart';
import 'package:medbill_core/medbill_core.dart';

import '../theme.dart';

class RecordPaymentScreen extends StatefulWidget {
  const RecordPaymentScreen({
    super.key,
    required this.bill,
    required this.repository,
  });

  final Bill bill;
  final MedbillRepository repository;

  @override
  State<RecordPaymentScreen> createState() => _RecordPaymentScreenState();
}

class _RecordPaymentScreenState extends State<RecordPaymentScreen> {
  late final TextEditingController _amount;
  final _reference = TextEditingController();
  CollectionMethod _method = CollectionMethod.upi;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _amount = TextEditingController(
      text: widget.bill.outstandingAmount.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final parsed = double.tryParse(_amount.text.trim());
    if (parsed == null) {
      setState(() => _error = 'Enter a valid payment amount.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.repository.recordPayment(
        billId: widget.bill.id,
        amount: parsed,
        method: _method,
        reference: _reference.text,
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
      appBar: AppBar(title: const Text('Record payment')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.bill.invoiceNumber,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: MedbillTheme.ink,
                    ),
                  ),
                  Text(widget.bill.customerName),
                  const SizedBox(height: 8),
                  Text(
                    'Outstanding ${formatInr(widget.bill.outstandingAmount, showPaise: true)}',
                    style: const TextStyle(
                      color: MedbillTheme.danger,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('paymentAmountField'),
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Amount'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<CollectionMethod>(
            key: const Key('paymentMethodField'),
            initialValue: _method,
            decoration: const InputDecoration(labelText: 'Method'),
            items: const [
              DropdownMenuItem(
                value: CollectionMethod.cash,
                child: Text('Cash'),
              ),
              DropdownMenuItem(value: CollectionMethod.upi, child: Text('UPI')),
              DropdownMenuItem(
                value: CollectionMethod.cheque,
                child: Text('Cheque'),
              ),
              DropdownMenuItem(
                value: CollectionMethod.bankTransfer,
                child: Text('Bank transfer'),
              ),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => _method = value);
              }
            },
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('paymentReferenceField'),
            controller: _reference,
            decoration: const InputDecoration(
              labelText: 'Reference (optional)',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              key: const Key('paymentError'),
              style: const TextStyle(
                color: MedbillTheme.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            key: const Key('savePaymentButton'),
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving…' : 'Save payment'),
          ),
        ],
      ),
    );
  }
}
