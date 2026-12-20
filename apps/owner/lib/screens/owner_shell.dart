import 'package:material_ui/material_ui.dart';
import 'package:medbill_core/medbill_core.dart';

import 'accounts_screen.dart';
import 'dashboard_screen.dart';
import 'orders_screen.dart';
import 'sales_screen.dart';
import 'stock_screen.dart';

class OwnerShell extends StatefulWidget {
  const OwnerShell({
    super.key,
    required this.session,
    required this.repository,
    required this.now,
    required this.onSignedOut,
  });

  final OwnerSession session;
  final MedbillRepository repository;
  final DateTime Function() now;
  final VoidCallback onSignedOut;

  @override
  State<OwnerShell> createState() => _OwnerShellState();
}

class _OwnerShellState extends State<OwnerShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(
        session: widget.session,
        repository: widget.repository,
        now: widget.now,
        onOpenSales: () => setState(() => _index = 1),
        onOpenStock: () => setState(() => _index = 2),
        onOpenOrders: () => setState(() => _index = 3),
        onOpenAccounts: () => setState(() => _index = 4),
        onSignedOut: widget.onSignedOut,
      ),
      SalesScreen(repository: widget.repository, now: widget.now),
      StockScreen(repository: widget.repository),
      OrdersScreen(repository: widget.repository, now: widget.now),
      AccountsScreen(repository: widget.repository, now: widget.now),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Sales',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Stock',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_cart_outlined),
            selectedIcon: Icon(Icons.shopping_cart),
            label: 'Orders',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Accounts',
          ),
        ],
      ),
    );
  }
}
