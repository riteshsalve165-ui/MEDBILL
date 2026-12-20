import 'package:material_ui/material_ui.dart';
import 'package:medbill_core/medbill_core.dart';

import 'screens/login_screen.dart';
import 'screens/owner_shell.dart';
import 'theme.dart';

class MedbillOwnerApp extends StatefulWidget {
  const MedbillOwnerApp({
    super.key,
    required this.auth,
    required this.repository,
    this.now = DateTime.now,
  });

  final OwnerAuth auth;
  final MedbillRepository repository;
  final DateTime Function() now;

  @override
  State<MedbillOwnerApp> createState() => _MedbillOwnerAppState();
}

class _MedbillOwnerAppState extends State<MedbillOwnerApp> {
  OwnerSession? _session;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MedBill Owner',
      debugShowCheckedModeBanner: false,
      theme: MedbillTheme.light(),
      home: _session == null
          ? LoginScreen(
              auth: widget.auth,
              onSignedIn: (session) => setState(() => _session = session),
            )
          : OwnerShell(
              session: _session!,
              repository: widget.repository,
              now: widget.now,
              onSignedOut: () => setState(() => _session = null),
            ),
    );
  }
}
