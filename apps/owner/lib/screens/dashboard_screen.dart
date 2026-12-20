import 'package:material_ui/material_ui.dart';
import 'package:medbill_core/medbill_core.dart';

import '../theme.dart';
import '../widgets/metric_card.dart';
import '../widgets/section_header.dart';
import '../widgets/status_chip.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.session,
    required this.repository,
    required this.now,
    required this.onOpenSales,
    required this.onOpenStock,
    required this.onOpenOrders,
    required this.onOpenAccounts,
    required this.onSignedOut,
  });

  final OwnerSession session;
  final MedbillRepository repository;
  final DateTime Function() now;
  final VoidCallback onOpenSales;
  final VoidCallback onOpenStock;
  final VoidCallback onOpenOrders;
  final VoidCallback onOpenAccounts;
  final VoidCallback onSignedOut;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<DashboardSnapshot> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.repository.loadDashboard();
  }

  Future<void> _reload() async {
    final next = widget.repository.loadDashboard();
    setState(() {
      _future = next;
    });
    await next;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Owner dashboard'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: widget.onSignedOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: FutureBuilder<DashboardSnapshot>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || snapshot.data == null) {
            return _ErrorState(onRetry: _reload);
          }
          return RefreshIndicator(
            onRefresh: _reload,
            child: _DashboardBody(
              session: widget.session,
              data: snapshot.data!,
              now: widget.now,
              onOpenSales: widget.onOpenSales,
              onOpenStock: widget.onOpenStock,
              onOpenOrders: widget.onOpenOrders,
              onOpenAccounts: widget.onOpenAccounts,
            ),
          );
        },
      ),
    );
  }
}

class _DashboardBody extends StatelessWidget {
  const _DashboardBody({
    required this.session,
    required this.data,
    required this.now,
    required this.onOpenSales,
    required this.onOpenStock,
    required this.onOpenOrders,
    required this.onOpenAccounts,
  });

  final OwnerSession session;
  final DashboardSnapshot data;
  final DateTime Function() now;
  final VoidCallback onOpenSales;
  final VoidCallback onOpenStock;
  final VoidCallback onOpenOrders;
  final VoidCallback onOpenAccounts;

  @override
  Widget build(BuildContext context) {
    final maxDay = data.salesByDay.fold<double>(
      1,
      (max, day) => day.amount > max ? day.amount : max,
    );

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text(
              session.businessName,
              style: const TextStyle(
                color: MedbillTheme.ink,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${session.displayName} · ${formatFullDate(data.asOf)}',
              style: const TextStyle(color: MedbillTheme.muted),
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: MediaQuery.sizeOf(context).width >= 700 ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              mainAxisExtent: 148,
              children: [
                MetricCard(
                  label: "Today's sales",
                  value: formatInr(data.todaySalesTotal),
                  caption: '${data.todaySalesCount} bills',
                  icon: Icons.point_of_sale_outlined,
                  onTap: onOpenSales,
                ),
                MetricCard(
                  label: 'Collections',
                  value: formatInr(data.todayCollectionsTotal),
                  caption: '${data.todayCollectionsCount} receipts today',
                  icon: Icons.payments_outlined,
                  tone: MedbillTheme.success,
                  onTap: onOpenAccounts,
                ),
                MetricCard(
                  label: 'Receivables',
                  value: formatInr(data.outstandingTotal),
                  caption: '${formatInr(data.overdueTotal)} overdue',
                  icon: Icons.schedule_outlined,
                  tone: MedbillTheme.warning,
                  onTap: onOpenAccounts,
                ),
                MetricCard(
                  label: 'Stock alerts',
                  value: '${data.stockAlerts.length}',
                  caption: 'Need attention',
                  icon: Icons.warning_amber_outlined,
                  tone: MedbillTheme.danger,
                  onTap: onOpenStock,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                key: const Key('dashboardOrdersLink'),
                leading: const Icon(
                  Icons.shopping_cart_outlined,
                  color: MedbillTheme.teal,
                ),
                title: const Text('Purchase orders'),
                subtitle: const Text(
                  'Shortage report, sudden sales, and auto reorder',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: onOpenOrders,
              ),
            ),
            const SizedBox(height: 22),
            const SectionHeader(title: 'Sales, last 7 days'),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
                child: SizedBox(
                  height: 132,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final day in data.salesByDay)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Column(
                              children: [
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: Container(
                                      key: Key(
                                        'salesBar-${day.day.year}-${day.day.month}-${day.day.day}',
                                      ),
                                      width: double.infinity,
                                      height:
                                          96 *
                                          (day.amount / maxDay).clamp(
                                            0.08,
                                            1.0,
                                          ),
                                      decoration: BoxDecoration(
                                        color: MedbillTheme.teal.withValues(
                                          alpha: isSameDay(day.day, data.asOf)
                                              ? 1
                                              : 0.45,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  formatDayMonth(day.day).split(' ').first,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: MedbillTheme.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            SectionHeader(
              title: 'Stock alerts',
              actionLabel: 'View all',
              onAction: onOpenStock,
            ),
            const SizedBox(height: 8),
            if (data.stockAlerts.isEmpty)
              const _EmptyNote('No stock alerts right now.')
            else
              ...data.stockAlerts.take(3).map(_AlertTile.new),
            const SizedBox(height: 18),
            SectionHeader(
              title: 'Recent sales',
              actionLabel: 'View all',
              onAction: onOpenSales,
            ),
            const SizedBox(height: 8),
            ...data.recentSales
                .take(5)
                .map((sale) => _SaleTile(sale: sale, now: now())),
            const SizedBox(height: 18),
            SectionHeader(
              title: 'Recent collections',
              actionLabel: 'View all',
              onAction: onOpenAccounts,
            ),
            const SizedBox(height: 8),
            ...data.recentCollections
                .take(4)
                .map((item) => _CollectionTile(collection: item, now: now())),
          ],
        ),
      ),
    );
  }
}

class _AlertTile extends StatelessWidget {
  const _AlertTile(this.alert);

  final StockAlert alert;

  @override
  Widget build(BuildContext context) {
    final color = switch (alert.kind) {
      StockAlertKind.expired => MedbillTheme.danger,
      StockAlertKind.nearExpiry => MedbillTheme.warning,
      StockAlertKind.lowStock => MedbillTheme.tealDark,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          leading: Icon(Icons.inventory_2_outlined, color: color),
          title: Text(alert.item.productName),
          subtitle: Text(alert.detail),
          trailing: StatusChip(label: alert.kindLabel, color: color),
        ),
      ),
    );
  }
}

class _SaleTile extends StatelessWidget {
  const _SaleTile({required this.sale, required this.now});

  final Sale sale;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          title: Text(sale.customerName),
          subtitle: Text(
            '${sale.invoiceNumber} · ${formatRelativeDay(sale.billedAt, now)}',
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatInr(sale.amount),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              StatusChip.sale(sale.statusLabel),
            ],
          ),
        ),
      ),
    );
  }
}

class _CollectionTile extends StatelessWidget {
  const _CollectionTile({required this.collection, required this.now});

  final Collection collection;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          title: Text(collection.customerName),
          subtitle: Text(
            '${collection.methodLabel} · ${formatRelativeDay(collection.collectedAt, now)}',
          ),
          trailing: Text(
            formatInr(collection.amount),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: MedbillTheme.success,
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote(this.text);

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

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Could not load the dashboard.'),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
