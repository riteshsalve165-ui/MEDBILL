import 'package:material_ui/material_ui.dart';
import 'package:medbill_core/medbill_core.dart';

import '../theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.auth,
    required this.initialServerUrl,
    required this.onSignedIn,
  });

  final PinAuth auth;
  final String initialServerUrl;
  final ValueChanged<SignedInErp> onSignedIn;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final TextEditingController _serverUrl;
  final _pin = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscure = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _serverUrl = TextEditingController(text: widget.initialServerUrl);
  }

  @override
  void didUpdateWidget(LoginScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialServerUrl != widget.initialServerUrl &&
        _serverUrl.text == oldWidget.initialServerUrl) {
      _serverUrl.text = widget.initialServerUrl;
    }
  }

  @override
  void dispose() {
    _serverUrl.dispose();
    _pin.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _submitting = true);
    try {
      final session = await widget.auth.signIn(
        serverUrl: _serverUrl.text,
        pin: _pin.text,
      );
      if (!mounted) {
        return;
      }
      widget.onSignedIn(session);
    } on AuthException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _error = error.message);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _error = error.toString());
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: MedbillTheme.teal,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.receipt_long_outlined,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'MedBill ERP',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: MedbillTheme.ink,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Billing sign-in',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(color: MedbillTheme.muted),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Sign in with the ERP PIN to view live bills, parties, and outstanding amounts.',
                      style: TextStyle(color: MedbillTheme.muted, height: 1.4),
                    ),
                    const SizedBox(height: 28),
                    TextFormField(
                      key: const Key('serverUrlField'),
                      controller: _serverUrl,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Server URL',
                        prefixIcon: Icon(Icons.dns_outlined),
                      ),
                      validator: (value) {
                        try {
                          normalizeServerUrl(value ?? '');
                          return null;
                        } catch (error) {
                          return error.toString().replaceFirst(
                            'Invalid argument(s): ',
                            '',
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      key: const Key('pinField'),
                      controller: _pin,
                      obscureText: _obscure,
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: 'ERP PIN',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: _obscure ? 'Show PIN' : 'Hide PIN',
                          onPressed: () => setState(() => _obscure = !_obscure),
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter the ERP PIN';
                        }
                        return null;
                      },
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        key: const Key('loginError'),
                        style: const TextStyle(
                          color: MedbillTheme.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      key: const Key('signInButton'),
                      onPressed: _submitting ? null : _submit,
                      child: Text(_submitting ? 'Signing in…' : 'Sign in'),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE1E8E6)),
                      ),
                      child: const Text(
                        'Phone and ERP PC must be on the same WiFi. Default server: http://10.147.42.82:5059. Firm: RITESH PHARMA. Save Bill and Payment are not saved to ERP yet.',
                        style: TextStyle(
                          color: MedbillTheme.muted,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
