/// Sample Owner login for this first version.
///
/// Replace [SampleOwnerAuth] with a real identity service when the shared
/// backend is available. Do not reuse these values in production.
class DemoOwnerCredentials {
  static const username = 'owner';
  static const password = 'MedBill@2026';
  static const displayName = 'Business Owner';
  static const businessName = 'MedBill Distributors';
}

/// Sample Billing login, separate from the Owner demo account.
class DemoBillingCredentials {
  static const username = 'billing';
  static const password = 'Billing@2026';
  static const displayName = 'Billing Desk';
  static const businessName = 'MedBill Distributors';
}
