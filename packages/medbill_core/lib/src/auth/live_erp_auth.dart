import '../erp/live_erp_client.dart';
import '../erp/live_erp_config.dart';
import '../erp/live_erp_mapper.dart';
import 'owner_auth.dart';
import 'pin_auth.dart';

class LiveErpAuth implements PinAuth {
  LiveErpAuth(this.client);

  final LiveErpClient client;

  @override
  Future<SignedInErp> signIn({
    required String serverUrl,
    required String pin,
  }) async {
    try {
      await client.login(serverUrl: serverUrl, pin: pin);
    } on AuthException {
      rethrow;
    } on LiveErpException catch (error) {
      throw AuthException(error.message);
    }
    try {
      final status = mapStatus(await client.get(LiveErpConfig.statusPath));
      if (status.firmName.isNotEmpty) {
        client.firmName = status.firmName;
      }
    } catch (_) {
      // Status is useful after login, but a missing status must not block view.
    }
    return SignedInErp(
      serverUrl: client.serverUrl ?? serverUrl,
      firmName: client.firmName,
      displayName: client.firmName,
    );
  }

  @override
  Future<void> signOut() async {
    try {
      await client.logout();
    } on LiveErpException {
      client.sessionToken = null;
    }
  }
}
