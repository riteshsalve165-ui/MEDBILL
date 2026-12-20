import 'package:material_ui/material_ui.dart';
import 'package:medbill_core/medbill_core.dart';

import 'bills_screen.dart';
import 'create_bill_screen.dart';
import 'outstanding_screen.dart';

class BillingShell extends StatefulWidget {
  const BillingShell({
    super.key,
    required this.session,
    required this.repository,
    required this.now,
    required this.onSignedOut,
  });

  final BillingSession session;
  final MedbillRepository repository;
  final DateTime Function() now;
  final VoidCallback onSignedOut;

  @override
  State<BillingShell> createState() => _BillingShellState();
}

class _BillingShellState extends State<BillingShell> {
  int _index = 0;
  int _refreshToken = 0;

  Future<void> _openCreateBill() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            CreateBillScreen(repository: widget.repository, now: widget.now),
      ),
    );
    if (created == true && mounted) {
      setState(() => _refreshToken += 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      BillsScreen(
        key: ValueKey('bills-$_refreshToken'),
        session: widget.session,
        repository: widget.repository,
        now: widget.now,
        onSignedOut: widget.onSignedOut,
        onCreateBill: _openCreateBill,
        onChanged: () => setState(() => _refreshToken += 1),
      ),
      OutstandingScreen(
        key: ValueKey('outstanding-$_refreshToken'),
        repository: widget.repository,
        now: widget.now,
        onChanged: () => setState(() => _refreshToken += 1),
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      floatingActionButton: _index == 0
          ? FloatingActionButton.extended(
              key: const Key('newBillButton'),
              onPressed: _openCreateBill,
              icon: const Icon(Icons.add),
              label: Text(
                widget.repository.supportsErpWrites
                    ? 'New bill'
                    : 'New bill (not saved)',
              ),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Bills',
          ),
          NavigationDestination(
            icon: Icon(Icons.pending_actions_outlined),
            selectedIcon: Icon(Icons.pending_actions),
            label: 'Outstanding',
          ),
        ],
      ),
    );
  }
}
