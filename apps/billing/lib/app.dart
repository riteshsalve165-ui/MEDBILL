import 'package:material_ui/material_ui.dart';
import 'package:medbill_core/medbill_core.dart';

import 'screens/billing_shell.dart';
import 'screens/login_screen.dart';
import 'theme.dart';

class MedbillBillingApp extends StatefulWidget {
  const MedbillBillingApp({
    super.key,
    required this.auth,
    required this.repository,
    this.now = DateTime.now,
  });

  final BillingAuth auth;
  final MedbillRepository repository;
  final DateTime Function() now;

  @override
  State<MedbillBillingApp> createState() => _MedbillBillingAppState();
}

class _MedbillBillingAppState extends State<MedbillBillingApp> {
  BillingSession? _session;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MedBill Billing',
      debugShowCheckedModeBanner: false,
      theme: MedbillTheme.light(),
      home: _session == null
          ? LoginScreen(
              auth: widget.auth,
              onSignedIn: (session) => setState(() => _session = session),
            )
          : BillingShell(
              session: _session!,
              repository: widget.repository,
              now: widget.now,
              onSignedOut: () => setState(() => _session = null),
            ),
    );
  }
}
