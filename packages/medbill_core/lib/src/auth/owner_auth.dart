import '../models/owner_session.dart';
import 'demo_credentials.dart';

/// Owner sign-in. Later apps can add their own auth types against the same
/// backend without changing this Owner contract.
abstract class OwnerAuth {
  Future<OwnerSession> signIn({
    required String username,
    required String password,
  });
}

class AuthException implements Exception {
  AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Local credential check used until a shared backend exists.
class SampleOwnerAuth implements OwnerAuth {
  @override
  Future<OwnerSession> signIn({
    required String username,
    required String password,
  }) async {
    final normalizedUser = username.trim().toLowerCase();
    if (normalizedUser == DemoOwnerCredentials.username &&
        password == DemoOwnerCredentials.password) {
      return const OwnerSession(
        username: DemoOwnerCredentials.username,
        displayName: DemoOwnerCredentials.displayName,
        businessName: DemoOwnerCredentials.businessName,
      );
    }
    throw AuthException('Username or password is incorrect.');
  }
}
