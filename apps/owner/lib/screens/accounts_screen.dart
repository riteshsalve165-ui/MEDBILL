import 'package:material_ui/material_ui.dart';
import 'package:medbill_core/medbill_core.dart';

import '../theme.dart';
import '../widgets/status_chip.dart';

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({
    super.key,
    required this.repository,
    required this.now,
  });

  final MedbillRepository repository;
  final DateTime Function() now;

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  late Future<_AccountsView> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_AccountsView> _load() async {
    final receivables = await widget.repository.listReceivables();
    final collections = await widget.repository.listCollections();
    final parties = await widget.repository.listParties();
    return _AccountsView(
      receivables: receivables,
      collections: collections,
      parties: parties,
    );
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
      appBar: AppBar(title: const Text('Accounts')),
      body: FutureBuilder<_AccountsView>(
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
          final today = widget.now();
          final outstanding = data.receivables.fold<double>(
            0,
            (sum, item) => sum + item.amountDue,
          );
          final overdue = data.receivables
              .where((item) => item.isOverdueOn(today))
              .fold<double>(0, (sum, item) => sum + item.amountDue);
          final todayCollections = data.collections
              .where((item) => isSameDay(item.collectedAt, today))
              .fold<double>(0, (sum, item) => sum + item.amount);

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _SummaryCard(
                        label: 'Outstanding',
                        value: formatInr(outstanding),
                        caption: '${formatInr(overdue)} overdue',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SummaryCard(
                        label: 'Collected today',
                        value: formatInr(todayCollections),
                        caption: 'Cash, UPI, cheque, bank',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'Outstanding receivables',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: MedbillTheme.ink,
                  ),
                ),
                const SizedBox(height: 8),
                if (data.receivables.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No outstanding balances.'),
                    ),
                  )
                else
                  ...data.receivables.map((item) {
                    final days = item.daysOverdueOn(today);
                    final overdueLabel = days > 0
                        ? '$days days overdue'
                        : 'Due ${formatDayMonth(item.dueDate)}';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          title: Text(item.customerName),
                          subtitle: Text(
                            '${item.invoiceNumber} · $overdueLabel',
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                formatInr(item.amountDue),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              StatusChip(
                                label: days > 0 ? 'Overdue' : 'Open',
                                color: days > 0
                                    ? MedbillTheme.danger
                                    : MedbillTheme.warning,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 16),
                const Text(
                  'Parties',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: MedbillTheme.ink,
                  ),
                ),
                const SizedBox(height: 8),
                if (data.parties.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No parties returned by the ERP.'),
                    ),
                  )
                else
                  ...data.parties.map(
                    (party) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          title: Text(party.name),
                          subtitle: Text(
                            [
                              if ((party.kind ?? '').isNotEmpty) party.kind,
                              if ((party.phone ?? '').isNotEmpty) party.phone,
                            ].join(' · '),
                          ),
                          trailing: party.outstanding == null
                              ? null
                              : Text(
                                  formatInr(party.outstanding!),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                const Text(
                  'Collections',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: MedbillTheme.ink,
                  ),
                ),
                const SizedBox(height: 8),
                ...data.collections.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        title: Text(item.customerName),
                        subtitle: Text(
                          '${item.methodLabel}${item.reference == null ? '' : ' · ${item.reference}'}\n${formatRelativeDay(item.collectedAt, today)}',
                        ),
                        isThreeLine: true,
                        trailing: Text(
                          formatInr(item.amount),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: MedbillTheme.success,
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

class _AccountsView {
  const _AccountsView({
    required this.receivables,
    required this.collections,
    required this.parties,
  });

  final List<Receivable> receivables;
  final List<Collection> collections;
  final List<Party> parties;
}
