import 'dart:convert';
import 'dart:io';

import 'package:medbill_core/medbill_core.dart';
import 'package:test/test.dart';

void main() {
  late HttpServer server;
  late String baseUrl;
  final requests = <HttpRequestSnapshot>[];

  setUp(() async {
    requests.clear();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    baseUrl = 'http://127.0.0.1:${server.port}';
    server.listen((request) async {
      final body = await utf8.decodeStream(request);
      requests.add(
        HttpRequestSnapshot(
          method: request.method,
          path: request.uri.path,
          query: request.uri.query,
          authorization: request.headers.value('authorization'),
          contentType: request.headers.value('content-type'),
          erpToken: request.headers.value('x-erp-token'),
          body: body,
        ),
      );
      request.response.headers.contentType = ContentType.json;
      switch (request.uri.path) {
        case '/api/mobile/login':
          final payload = jsonDecode(body) as Map;
          if (payload['pin'] == 'MEDBILL') {
            request.response.write(
              jsonEncode({'session': 'sess-1', 'firm': 'RITESH PHARMA'}),
            );
          } else {
            request.response.statusCode = 401;
            request.response.write(jsonEncode({'error': 'bad pin'}));
          }
        case '/api/mobile/status':
          request.response.write(
            jsonEncode({'ok': true, 'firm': 'RITESH PHARMA'}),
          );
        case '/api/mobile/home':
          request.response.write(
            jsonEncode({
              'today_sales': 1200,
              'outstanding': 400,
              'sales': [
                {
                  'id': 's1',
                  'invoice': 'INV-1',
                  'party': 'City Care',
                  'date': '2026-12-20',
                  'amount': 1200,
                  'status': 'unpaid',
                },
              ],
            }),
          );
        case '/api/mobile/stock':
          request.response.write(
            jsonEncode({
              'stock': [
                {
                  'code': 'PCM-650',
                  'name': 'Paracetamol 650 mg',
                  'qty': 18,
                  'reorder': 40,
                  'batch': 'PC2409A',
                  'unit': 'strips',
                  'expiry': '2027-09-01',
                  'rate': 820,
                  'gst': 12,
                },
              ],
            }),
          );
        case '/api/mobile/parties':
          request.response.write(
            jsonEncode({
              'parties': [
                {'id': 'p1', 'name': 'City Care', 'type': 'customer'},
              ],
            }),
          );
        case '/api/mobile/outstanding':
          request.response.write(
            jsonEncode({
              'outstanding': [
                {
                  'id': 'r1',
                  'party': 'City Care',
                  'invoice': 'INV-1',
                  'due': 400,
                  'due_date': '2026-12-27',
                },
              ],
            }),
          );
        case '/api/mobile/sales':
          request.response.write(
            jsonEncode({
              'sales': [
                {
                  'id': 's1',
                  'invoice': 'INV-1',
                  'party': 'City Care',
                  'date': '2026-12-20T09:15:00',
                  'amount': 1200,
                  'paid': 0,
                  'items': [
                    {
                      'code': 'PCM-650',
                      'name': 'Paracetamol 650 mg',
                      'qty': 2,
                      'unit': 'strips',
                      'rate': 100,
                      'gst': 12,
                    },
                  ],
                },
              ],
            }),
          );
        case '/api/mobile/logout':
          request.response.write(jsonEncode({'ok': true}));
        default:
          request.response.statusCode = 404;
          request.response.write(jsonEncode({'error': 'missing'}));
      }
      await request.response.close();
    });
  });

  tearDown(() async {
    await server.close(force: true);
  });

  test(
    'login posts the PIN and later requests send the bearer session',
    () async {
      final client = LiveErpClient();
      final auth = LiveErpAuth(client);

      final signedIn = await auth.signIn(serverUrl: baseUrl, pin: 'MEDBILL');

      expect(signedIn.firmName, 'RITESH PHARMA');
      expect(client.sessionToken, 'sess-1');
      expect(requests.first.path, '/api/mobile/login');
      expect(jsonDecode(requests.first.body), {'pin': 'MEDBILL'});
      expect(requests.first.authorization, isNull);
      expect(requests.first.erpToken, isNull);

      final repository = LiveErpRepository(
        client: client,
        now: () => DateTime(2026, 12, 20, 17),
      );
      final stock = await repository.listStock(query: 'pcm');
      expect(stock, hasLength(1));
      expect(stock.first.productName, 'Paracetamol 650 mg');
      expect(requests.last.authorization, 'Bearer sess-1');
      expect(requests.last.contentType, contains('application/json'));
      expect(requests.last.query, 'q=pcm');
      expect(requests.last.erpToken, isNull);

      final sales = await repository.listSales();
      expect(sales.single.invoiceNumber, 'INV-1');
      final bills = await repository.listBills();
      expect(bills.single.customerName, 'City Care');
      final parties = await repository.listParties();
      expect(parties.single.name, 'City Care');
      final outstanding = await repository.listReceivables();
      expect(outstanding.single.amountDue, 400);
      final dashboard = await repository.loadDashboard();
      expect(dashboard.todaySalesTotal, 1200);
      expect(dashboard.outstandingTotal, 400);

      expect(repository.supportsErpWrites, isFalse);
      expect(
        () => repository.createBill(customerName: 'City Care', lines: const []),
        throwsA(
          isA<LiveErpException>().having(
            (error) => error.message,
            'message',
            LiveErpConfig.saveBillUnavailable,
          ),
        ),
      );
      expect(
        () => repository.recordPayment(
          billId: 's1',
          amount: 10,
          method: CollectionMethod.cash,
        ),
        throwsA(
          isA<LiveErpException>().having(
            (error) => error.message,
            'message',
            LiveErpConfig.savePaymentUnavailable,
          ),
        ),
      );
      expect(
        () => repository.createAutoPurchaseOrder(supplierName: 'Apex'),
        throwsA(
          isA<LiveErpException>().having(
            (error) => error.message,
            'message',
            LiveErpConfig.savePurchaseOrderUnavailable,
          ),
        ),
      );

      await auth.signOut();
      expect(client.sessionToken, isNull);
      expect(requests.any((item) => item.path == '/api/mobile/logout'), isTrue);
    },
  );

  test('rejects a wrong PIN and refuses port 5058', () async {
    final auth = LiveErpAuth(LiveErpClient());
    expect(
      () => auth.signIn(serverUrl: baseUrl, pin: 'WRONG'),
      throwsA(isA<AuthException>()),
    );
    expect(
      () => normalizeServerUrl('http://10.147.42.82:5058'),
      throwsArgumentError,
    );
    expect(
      normalizeServerUrl('http://10.147.42.82:5059'),
      LiveErpConfig.defaultServerUrl,
    );
  });
}

class HttpRequestSnapshot {
  HttpRequestSnapshot({
    required this.method,
    required this.path,
    required this.query,
    required this.authorization,
    required this.contentType,
    required this.erpToken,
    required this.body,
  });

  final String method;
  final String path;
  final String query;
  final String? authorization;
  final String? contentType;
  final String? erpToken;
  final String body;
}
