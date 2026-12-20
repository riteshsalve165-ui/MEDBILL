import 'dart:convert';

import 'package:http/http.dart' as http;

import '../auth/owner_auth.dart';
import 'json_read.dart';
import 'live_erp_config.dart';

class LiveErpException implements Exception {
  LiveErpException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// HTTP client for the live MedBill mobile API.
///
/// After login, every request sends `Authorization: Bearer <session>` and
/// `Content-Type: application/json`. The desktop `X-ERP-TOKEN` is never sent.
class LiveErpClient {
  LiveErpClient({http.Client? httpClient, Duration? timeout})
    : _http = httpClient ?? http.Client(),
      _timeout = timeout ?? const Duration(seconds: 20);

  final http.Client _http;
  final Duration _timeout;

  String? serverUrl;
  String? sessionToken;
  String firmName = LiveErpConfig.defaultFirmName;

  bool get isSignedIn =>
      serverUrl != null && sessionToken != null && sessionToken!.isNotEmpty;

  Future<void> login({required String serverUrl, required String pin}) async {
    final url = normalizeServerUrl(serverUrl);
    final trimmedPin = pin.trim();
    if (trimmedPin.isEmpty) {
      throw AuthException('Enter the ERP PIN.');
    }
    this.serverUrl = url;
    sessionToken = null;

    final payload = await _send(
      method: 'POST',
      path: LiveErpConfig.loginPath,
      body: {'pin': trimmedPin},
      authenticated: false,
    );
    final token = readSessionToken(payload);
    if (token == null || token.isEmpty) {
      throw AuthException('The ERP did not return a session.');
    }
    sessionToken = token;
    final map = asMap(payload);
    final firm = readString(map, const [
      'firm',
      'firm_name',
      'firmName',
      'company',
      'company_name',
      'business',
      'business_name',
    ]);
    if (firm.isNotEmpty) {
      firmName = firm;
    } else {
      final nested = asMap(firstValue(map, const ['data', 'result', 'user']));
      final nestedFirm = readString(nested, const [
        'firm',
        'firm_name',
        'firmName',
        'company',
        'company_name',
      ]);
      if (nestedFirm.isNotEmpty) {
        firmName = nestedFirm;
      }
    }
  }

  Future<dynamic> get(String path, {Map<String, String>? query}) {
    return _send(method: 'GET', path: path, query: query, authenticated: true);
  }

  Future<void> logout() async {
    if (!isSignedIn) {
      sessionToken = null;
      return;
    }
    try {
      await _send(
        method: 'POST',
        path: LiveErpConfig.logoutPath,
        authenticated: true,
      );
    } finally {
      sessionToken = null;
    }
  }

  Future<dynamic> _send({
    required String method,
    required String path,
    Map<String, String>? query,
    Map<String, dynamic>? body,
    required bool authenticated,
  }) async {
    final base = serverUrl;
    if (base == null || base.isEmpty) {
      throw LiveErpException('Enter the ERP server URL.');
    }
    final uri = Uri.parse('$base$path').replace(queryParameters: query);
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (authenticated) {
      final token = sessionToken;
      if (token == null || token.isEmpty) {
        throw AuthException('Sign in with the ERP PIN first.');
      }
      headers['Authorization'] = 'Bearer $token';
    }

    late final http.Response response;
    try {
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) {
        request.body = jsonEncode(body);
      }
      final streamed = await _http.send(request).timeout(_timeout);
      response = await http.Response.fromStream(streamed);
    } on Exception {
      throw LiveErpException(
        'Could not reach the ERP at $base. Phone and ERP PC must be on the same WiFi.',
      );
    }

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw AuthException('The ERP PIN or session was rejected.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw LiveErpException(
        'ERP request failed (${response.statusCode}) for $path.',
      );
    }
    if (response.body.trim().isEmpty) {
      return <String, dynamic>{};
    }
    try {
      return jsonDecode(response.body);
    } on FormatException {
      return {'message': response.body};
    }
  }
}
