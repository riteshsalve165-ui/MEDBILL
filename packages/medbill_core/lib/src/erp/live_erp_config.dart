/// Live MedBill ERP connection defaults for the Owner and Billing apps.
///
/// The phone and the ERP PC must be on the same WiFi. Port 5058 is not used.
class LiveErpConfig {
  static const defaultServerUrl = 'http://10.147.42.82:5059';
  static const defaultFirmName = 'RITESH PHARMA';
  static const unusedDesktopPort = 5058;

  static const loginPath = '/api/mobile/login';
  static const logoutPath = '/api/mobile/logout';
  static const statusPath = '/api/mobile/status';
  static const homePath = '/api/mobile/home';
  static const stockPath = '/api/mobile/stock';
  static const partiesPath = '/api/mobile/parties';
  static const outstandingPath = '/api/mobile/outstanding';
  static const salesPath = '/api/mobile/sales';

  static const saveBillUnavailable =
      'Save Bill is not in the mobile API yet. This bill was not saved to ERP.';
  static const savePaymentUnavailable =
      'Payment save is not in the mobile API yet. This payment was not saved to ERP.';
  static const savePurchaseOrderUnavailable =
      'Purchase Order save is not in the mobile API yet. This order was not saved to ERP.';
}

/// Normalizes a user-entered ERP base URL.
String normalizeServerUrl(String raw) {
  var value = raw.trim();
  if (value.isEmpty) {
    throw ArgumentError('Enter the ERP server URL.');
  }
  if (!value.contains('://')) {
    value = 'http://$value';
  }
  final uri = Uri.tryParse(value);
  if (uri == null || uri.host.isEmpty) {
    throw ArgumentError('Enter a valid ERP server URL.');
  }
  if (uri.scheme != 'http' && uri.scheme != 'https') {
    throw ArgumentError(
      'The ERP server URL must start with http:// or https://.',
    );
  }
  final port = uri.hasPort ? uri.port : (uri.scheme == 'https' ? 443 : 80);
  if (port == LiveErpConfig.unusedDesktopPort) {
    throw ArgumentError('Use port 5059. Port 5058 is not the mobile ERP API.');
  }
  final path = uri.path.endsWith('/') && uri.path.length > 1
      ? uri.path.substring(0, uri.path.length - 1)
      : uri.path;
  return Uri(
    scheme: uri.scheme,
    host: uri.host,
    port: uri.hasPort ? uri.port : null,
    path: path == '/' ? '' : path,
  ).toString().replaceAll(RegExp(r'/$'), '');
}
