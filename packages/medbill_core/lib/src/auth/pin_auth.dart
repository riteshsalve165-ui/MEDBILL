class SignedInErp {
  const SignedInErp({
    required this.serverUrl,
    required this.firmName,
    required this.displayName,
  });

  final String serverUrl;
  final String firmName;
  final String displayName;
}

/// PIN login against the live MedBill ERP, shared by Owner and Billing.
abstract class PinAuth {
  Future<SignedInErp> signIn({required String serverUrl, required String pin});

  Future<void> signOut();
}
