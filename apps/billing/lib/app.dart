import 'package:material_ui/material_ui.dart';
import 'package:medbill_core/medbill_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/billing_shell.dart';
import 'screens/login_screen.dart';
import 'theme.dart';

class MedbillBillingApp extends StatefulWidget {
  const MedbillBillingApp({
    super.key,
    required this.auth,
    required this.repository,
    this.now = DateTime.now,
    this.initialServerUrl,
  });

  final PinAuth auth;
  final MedbillRepository repository;
  final DateTime Function() now;
  final String? initialServerUrl;

  @override
  State<MedbillBillingApp> createState() => _MedbillBillingAppState();
}

class _MedbillBillingAppState extends State<MedbillBillingApp> {
  SignedInErp? _session;
  String _serverUrl = LiveErpConfig.defaultServerUrl;

  @override
  void initState() {
    super.initState();
    _serverUrl = widget.initialServerUrl ?? LiveErpConfig.defaultServerUrl;
    _restoreServerUrl();
  }

  Future<void> _restoreServerUrl() async {
    if (widget.initialServerUrl != null) {
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('medbill.serverUrl');
      if (saved != null && saved.trim().isNotEmpty && mounted) {
        setState(() => _serverUrl = saved);
      }
    } catch (_) {
      // Tests and first launch can run without stored preferences.
    }
  }

  Future<void> _onSignedIn(SignedInErp session) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('medbill.serverUrl', session.serverUrl);
    } catch (_) {}
    if (!mounted) {
      return;
    }
    setState(() {
      _session = session;
      _serverUrl = session.serverUrl;
    });
  }

  Future<void> _onSignedOut() async {
    await widget.auth.signOut();
    if (!mounted) {
      return;
    }
    setState(() => _session = null);
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    return MaterialApp(
      title: 'MedBill Billing',
      debugShowCheckedModeBanner: false,
      theme: MedbillTheme.light(),
      home: session == null
          ? LoginScreen(
              auth: widget.auth,
              initialServerUrl: _serverUrl,
              onSignedIn: _onSignedIn,
            )
          : BillingShell(
              session: BillingSession(
                username: 'erp',
                displayName: session.displayName,
                businessName: session.firmName,
              ),
              repository: widget.repository,
              now: widget.now,
              onSignedOut: _onSignedOut,
            ),
    );
  }
}
