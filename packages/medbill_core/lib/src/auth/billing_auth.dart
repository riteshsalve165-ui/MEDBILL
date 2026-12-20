import '../models/billing_session.dart';
import 'demo_credentials.dart';
import 'owner_auth.dart';

/// Billing desk sign-in. Separate from [OwnerAuth] so each app keeps its own
/// login until a shared identity service exists.
abstract class BillingAuth {
  Future<BillingSession> signIn({
    required String username,
    required String password,
  });
}

/// Local credential check used until a shared backend exists.
class SampleBillingAuth implements BillingAuth {
  @override
  Future<BillingSession> signIn({
    required String username,
    required String password,
  }) async {
    final normalizedUser = username.trim().toLowerCase();
    if (normalizedUser == DemoBillingCredentials.username &&
        password == DemoBillingCredentials.password) {
      return const BillingSession(
        username: DemoBillingCredentials.username,
        displayName: DemoBillingCredentials.displayName,
        businessName: DemoBillingCredentials.businessName,
      );
    }
    throw AuthException('Username or password is incorrect.');
  }
}
