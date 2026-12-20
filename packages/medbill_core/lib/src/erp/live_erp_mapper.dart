import '../billing/bill_math.dart';
import '../format/dates.dart';
import '../models/bill.dart';
import '../models/collection.dart';
import '../models/dashboard_snapshot.dart';
import '../models/erp_status.dart';
import '../models/party.dart';
import '../models/receivable.dart';
import '../models/sale.dart';
import '../models/stock_item.dart';
import 'json_read.dart';
import 'live_erp_config.dart';

class MappedStock {
  const MappedStock({required this.item, this.rate = 0, this.gstPercent = 0});

  final StockItem item;
  final double rate;
  final double gstPercent;
}

ErpStatus mapStatus(dynamic payload) {
  final map = asMap(payload);
  final nested = asMap(firstValue(map, const ['data', 'result']));
  final source = nested.isEmpty ? map : {...map, ...nested};
  final firm = readString(source, const [
    'firm',
    'firm_name',
    'firmName',
    'company',
    'company_name',
    'business_name',
  ], fallback: LiveErpConfig.defaultFirmName);
  final ok = source.isEmpty
      ? true
      : readBool(source, const [
          'ok',
          'success',
          'status',
          'online',
        ], fallback: true);
  return ErpStatus(
    ok: ok,
    firmName: firm,
    message: readString(source, const ['message', 'detail', 'status_text']),
  );
}

List<MappedStock> mapStock(dynamic payload) {
  return [
    for (final row in asList(
      payload,
      keys: const ['stock', 'items', 'products'],
    ))
      if (row is Map) mapStockRow(asMap(row)),
  ];
}

MappedStock mapStockRow(Map<String, dynamic> map) {
  final sku = readString(map, const [
    'sku',
    'code',
    'item_code',
    'itemCode',
    'product_code',
    'id',
  ], fallback: readString(map, const ['name', 'product_name', 'item_name']));
  final name = readString(map, const [
    'product_name',
    'productName',
    'item_name',
    'itemName',
    'name',
    'product',
  ], fallback: sku);
  final expires =
      readDate(map, const [
        'expires_on',
        'expiresOn',
        'expiry',
        'exp',
        'exp_date',
        'expiry_date',
      ]) ??
      DateTime(2099, 12, 31);
  return MappedStock(
    item: StockItem(
      sku: sku.isEmpty ? name : sku,
      productName: name.isEmpty ? sku : name,
      batchNumber: readString(map, const [
        'batch',
        'batch_number',
        'batchNumber',
        'batch_no',
      ], fallback: '—'),
      quantity: readInt(map, const [
        'quantity',
        'qty',
        'stock',
        'on_hand',
        'onHand',
        'closing',
        'balance',
      ]),
      reorderLevel: readInt(map, const [
        'reorder_level',
        'reorderLevel',
        'reorder',
        'min_qty',
        'minQty',
        'minimum',
      ]),
      unit: readString(map, const ['unit', 'uom', 'pack'], fallback: 'units'),
      expiresOn: expires,
    ),
    rate: readDouble(map, const [
      'rate',
      'sale_rate',
      'saleRate',
      'mrp',
      'ptr',
      'price',
    ]),
    gstPercent: readDouble(map, const [
      'gst',
      'gst_percent',
      'gstPercent',
      'tax',
      'tax_percent',
    ]),
  );
}

List<Party> mapParties(dynamic payload) {
  return [
    for (final row in asList(
      payload,
      keys: const ['parties', 'customers', 'accounts'],
    ))
      if (row is Map) mapParty(asMap(row)),
  ];
}

Party mapParty(Map<String, dynamic> map) {
  final name = readString(map, const [
    'name',
    'party',
    'party_name',
    'partyName',
    'customer',
    'customer_name',
    'account',
  ]);
  return Party(
    id: readString(map, const [
      'id',
      'code',
      'party_id',
      'partyId',
    ], fallback: name),
    name: name,
    kind: readString(map, const ['kind', 'type', 'party_type', 'group']),
    phone: readString(map, const ['phone', 'mobile', 'phone_no']),
    outstanding:
        firstValue(map, const ['outstanding', 'balance', 'due', 'closing']) ==
            null
        ? null
        : readDouble(map, const ['outstanding', 'balance', 'due', 'closing']),
  );
}

List<Sale> mapSales(dynamic payload) {
  var index = 0;
  return [
    for (final row in asList(
      payload,
      keys: const ['sales', 'bills', 'invoices'],
    ))
      if (row is Map) mapSale(asMap(row), index: index++),
  ];
}

Sale mapSale(Map<String, dynamic> map, {int index = 0}) {
  final invoice = readString(map, const [
    'invoice_number',
    'invoiceNumber',
    'invoice',
    'bill_no',
    'billNo',
    'inv_no',
    'voucher',
    'number',
  ], fallback: 'SALE-${index + 1}');
  final id = readString(map, const [
    'id',
    'sale_id',
    'bill_id',
  ], fallback: invoice);
  final lines = mapSaleLines(map);
  final amount = readDouble(map, const [
    'amount',
    'total',
    'grand_total',
    'grandTotal',
    'net',
    'net_amount',
    'bill_amount',
  ]);
  return Sale(
    id: id,
    invoiceNumber: invoice,
    customerName: readString(map, const [
      'customer_name',
      'customerName',
      'party',
      'party_name',
      'partyName',
      'customer',
      'account',
    ], fallback: 'Unknown party'),
    billedAt:
        readDate(map, const [
          'billed_at',
          'billedAt',
          'date',
          'bill_date',
          'invoice_date',
          'created_at',
        ]) ??
        DateTime.now(),
    amount: amount,
    itemCount: lines.isEmpty
        ? readInt(map, const ['item_count', 'itemCount', 'items', 'qty'])
        : lines.fold<int>(0, (sum, line) => sum + line.quantity),
    status: mapSaleStatus(map, amount: amount),
    lines: lines,
  );
}

List<SaleLine> mapSaleLines(Map<String, dynamic> map) {
  final raw = firstValue(map, const ['lines', 'items', 'details', 'products']);
  return [
    for (final row in asList(raw, keys: const ['lines', 'items']))
      if (row is Map)
        SaleLine(
          sku: readString(asMap(row), const [
            'sku',
            'code',
            'item_code',
            'id',
          ], fallback: readString(asMap(row), const ['name', 'product_name'])),
          productName: readString(asMap(row), const [
            'product_name',
            'productName',
            'name',
            'item_name',
          ], fallback: 'Item'),
          quantity: readInt(asMap(row), const ['quantity', 'qty']),
          unit: readString(asMap(row), const [
            'unit',
            'uom',
          ], fallback: 'units'),
        ),
  ];
}

SaleStatus mapSaleStatus(Map<String, dynamic> map, {required double amount}) {
  final status = readString(map, const [
    'status',
    'payment_status',
    'pay_status',
  ]).toLowerCase();
  if (status.contains('partial')) {
    return SaleStatus.partial;
  }
  if (status.contains('unpaid') ||
      status.contains('due') ||
      status.contains('credit') ||
      status.contains('pending')) {
    return SaleStatus.unpaid;
  }
  if (status.contains('paid')) {
    return SaleStatus.paid;
  }
  final paid = readDouble(map, const [
    'paid',
    'paid_amount',
    'paidAmount',
    'received',
  ]);
  final due = firstValue(map, const [
    'outstanding',
    'due',
    'balance',
    'amount_due',
  ]);
  if (due != null) {
    final outstanding = readDouble(map, const [
      'outstanding',
      'due',
      'balance',
      'amount_due',
    ]);
    if (outstanding <= 0) {
      return SaleStatus.paid;
    }
    if (paid > 0 && outstanding < amount) {
      return SaleStatus.partial;
    }
    return SaleStatus.unpaid;
  }
  if (paid > 0 && paid + 0.001 < amount) {
    return SaleStatus.partial;
  }
  if (paid + 0.001 >= amount && amount > 0) {
    return SaleStatus.paid;
  }
  return SaleStatus.unpaid;
}

List<Receivable> mapOutstanding(dynamic payload) {
  var index = 0;
  return [
    for (final row in asList(
      payload,
      keys: const ['outstanding', 'receivables', 'dues', 'accounts'],
    ))
      if (row is Map) mapReceivable(asMap(row), index: index++),
  ];
}

Receivable mapReceivable(Map<String, dynamic> map, {int index = 0}) {
  final invoice = readString(map, const [
    'invoice_number',
    'invoiceNumber',
    'invoice',
    'bill_no',
    'billNo',
  ], fallback: 'DUE-${index + 1}');
  return Receivable(
    id: readString(map, const ['id', 'bill_id'], fallback: invoice),
    customerName: readString(map, const [
      'customer_name',
      'customerName',
      'party',
      'party_name',
      'customer',
      'name',
    ], fallback: 'Unknown party'),
    invoiceNumber: invoice,
    amountDue: readDouble(map, const [
      'amount_due',
      'amountDue',
      'outstanding',
      'due',
      'balance',
      'amount',
    ]),
    dueDate:
        readDate(map, const ['due_date', 'dueDate', 'due', 'date']) ??
        DateTime.now(),
  );
}

Bill billFromSale(Sale sale, {Map<String, dynamic>? raw}) {
  final map = raw ?? <String, dynamic>{};
  final lines = [
    for (final line in sale.lines)
      BillLine(
        sku: line.sku,
        productName: line.productName,
        quantity: line.quantity,
        unit: line.unit,
        rate: 0,
        gstPercent: 0,
        taxableAmount: 0,
        gstAmount: 0,
        lineTotal: 0,
      ),
  ];
  if (raw != null) {
    final rawLines = firstValue(map, const ['lines', 'items', 'details']);
    if (rawLines != null) {
      lines
        ..clear()
        ..addAll([
          for (final row in asList(rawLines))
            if (row is Map) mapBillLine(asMap(row)),
        ]);
    }
  }
  final paid = sale.status == SaleStatus.paid
      ? sale.amount
      : readDouble(map, const [
          'paid',
          'paid_amount',
          'paidAmount',
          'received',
        ]);
  final taxable = lines.isEmpty
      ? readDouble(map, const ['taxable', 'taxable_total', 'taxableTotal'])
      : lines.fold<double>(0, (sum, line) => sum + line.taxableAmount);
  final gst = lines.isEmpty
      ? readDouble(map, const ['gst', 'gst_total', 'gstTotal', 'tax'])
      : lines.fold<double>(0, (sum, line) => sum + line.gstAmount);
  return Bill(
    id: sale.id,
    invoiceNumber: sale.invoiceNumber,
    customerName: sale.customerName,
    billedAt: sale.billedAt,
    dueDate:
        readDate(map, const ['due_date', 'dueDate', 'due']) ??
        sale.billedAt.add(const Duration(days: 7)),
    lines: lines,
    taxableTotal: taxable == 0 ? sale.amount - gst : taxable,
    gstTotal: gst,
    grandTotal: sale.amount,
    paidAmount: paid,
  );
}

BillLine mapBillLine(Map<String, dynamic> map) {
  final quantity = readInt(map, const ['quantity', 'qty'], fallback: 1);
  final rate = readDouble(map, const ['rate', 'price', 'sale_rate']);
  final gstPercent = readDouble(map, const [
    'gst',
    'gst_percent',
    'gstPercent',
    'tax',
  ]);
  final amounts = computeLineAmounts(
    quantity: quantity <= 0 ? 1 : quantity,
    rate: rate,
    gstPercent: gstPercent,
  );
  return BillLine(
    sku: readString(map, const ['sku', 'code', 'item_code'], fallback: 'ITEM'),
    productName: readString(map, const [
      'product_name',
      'name',
      'item_name',
    ], fallback: 'Item'),
    quantity: quantity,
    unit: readString(map, const ['unit', 'uom'], fallback: 'units'),
    rate: rate,
    gstPercent: gstPercent,
    taxableAmount: readDouble(map, const [
      'taxable',
      'taxable_amount',
    ], fallback: amounts.taxableAmount),
    gstAmount: readDouble(map, const [
      'gst_amount',
      'tax_amount',
    ], fallback: amounts.gstAmount),
    lineTotal: readDouble(map, const [
      'line_total',
      'amount',
      'total',
    ], fallback: amounts.lineTotal),
  );
}

List<Collection> mapCollections(dynamic payload) {
  final map = asMap(payload);
  final raw = firstValue(map, const [
    'collections',
    'receipts',
    'payments',
    'recent_collections',
  ]);
  var index = 0;
  return [
    for (final row in asList(
      raw ?? payload,
      keys: const ['collections', 'payments'],
    ))
      if (row is Map) mapCollection(asMap(row), index: index++),
  ];
}

Collection mapCollection(Map<String, dynamic> map, {int index = 0}) {
  return Collection(
    id: readString(map, const ['id'], fallback: 'c-${index + 1}'),
    customerName: readString(map, const [
      'customer_name',
      'party',
      'party_name',
      'customer',
    ], fallback: 'Unknown party'),
    amount: readDouble(map, const ['amount', 'received', 'paid']),
    collectedAt:
        readDate(map, const ['collected_at', 'date', 'paid_at']) ??
        DateTime.now(),
    method: mapMethod(
      readString(map, const ['method', 'mode', 'payment_mode']),
    ),
    reference: readString(map, const ['reference', 'ref', 'txn']),
    invoiceNumber: readString(map, const [
      'invoice',
      'invoice_number',
      'bill_no',
    ]),
  );
}

CollectionMethod mapMethod(String raw) {
  final value = raw.toLowerCase();
  if (value.contains('upi')) {
    return CollectionMethod.upi;
  }
  if (value.contains('cheque') || value.contains('check')) {
    return CollectionMethod.cheque;
  }
  if (value.contains('bank') ||
      value.contains('neft') ||
      value.contains('rtgs')) {
    return CollectionMethod.bankTransfer;
  }
  return CollectionMethod.cash;
}

DashboardSnapshot composeDashboard({
  required DateTime now,
  required dynamic home,
  required List<Sale> sales,
  required List<StockItem> stock,
  required List<Receivable> receivables,
  required List<Collection> collections,
}) {
  final map = asMap(home);
  final nested = asMap(firstValue(map, const ['data', 'result', 'home']));
  final source = nested.isEmpty ? map : {...map, ...nested};
  final today = DateTime(now.year, now.month, now.day);
  final todaySales = sales
      .where((sale) => isSameDay(sale.billedAt, now))
      .toList();
  final todayCollections = collections
      .where((item) => isSameDay(item.collectedAt, now))
      .toList();
  final recentSales = [...sales]
    ..sort((a, b) => b.billedAt.compareTo(a.billedAt));
  final recentCollections = [...collections]
    ..sort((a, b) => b.collectedAt.compareTo(a.collectedAt));
  final sortedReceivables = [...receivables]
    ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

  final salesByDay = <DailySalesTotal>[];
  final homeDays = asList(
    firstValue(source, const ['sales_by_day', 'salesByDay', 'week']),
  );
  if (homeDays.isNotEmpty) {
    for (final row in homeDays) {
      if (row is! Map) {
        continue;
      }
      final dayMap = asMap(row);
      salesByDay.add(
        DailySalesTotal(
          day: readDate(dayMap, const ['day', 'date']) ?? today,
          amount: readDouble(dayMap, const ['amount', 'total', 'sales']),
        ),
      );
    }
  } else {
    for (var daysAgo = 6; daysAgo >= 0; daysAgo--) {
      final day = today.subtract(Duration(days: daysAgo));
      final amount = sales
          .where((sale) => isSameDay(sale.billedAt, day))
          .fold<double>(0, (sum, sale) => sum + sale.amount);
      salesByDay.add(DailySalesTotal(day: day, amount: amount));
    }
  }

  final homeSales = firstValue(source, const [
    'today_sales',
    'todaySales',
    'sales_today',
    'today_sales_total',
  ]);
  final homeOutstanding = firstValue(source, const [
    'outstanding',
    'outstanding_total',
    'receivables',
    'dues',
  ]);
  final homeCollections = firstValue(source, const [
    'today_collections',
    'collections_today',
    'todayCollections',
  ]);

  return DashboardSnapshot(
    asOf: now,
    todaySalesTotal: homeSales == null
        ? todaySales.fold<double>(0, (sum, sale) => sum + sale.amount)
        : readDouble(source, const [
            'today_sales',
            'todaySales',
            'sales_today',
            'today_sales_total',
          ]),
    todaySalesCount: readInt(source, const [
      'today_sales_count',
      'todaySalesCount',
      'bills_today',
    ], fallback: todaySales.length),
    recentSales: recentSales.take(8).toList(),
    salesByDay: salesByDay,
    stockAlerts: alertsFor(stock, now),
    outstandingTotal: homeOutstanding is num || homeOutstanding is String
        ? readDouble(source, const [
            'outstanding',
            'outstanding_total',
            'receivables',
            'dues',
          ])
        : sortedReceivables.fold<double>(
            0,
            (sum, item) => sum + item.amountDue,
          ),
    overdueTotal: sortedReceivables
        .where((item) => item.isOverdueOn(now))
        .fold<double>(0, (sum, item) => sum + item.amountDue),
    receivables: sortedReceivables,
    todayCollectionsTotal: homeCollections == null
        ? todayCollections.fold<double>(0, (sum, item) => sum + item.amount)
        : readDouble(source, const [
            'today_collections',
            'collections_today',
            'todayCollections',
          ]),
    todayCollectionsCount: readInt(source, const [
      'today_collections_count',
      'collections_count',
    ], fallback: todayCollections.length),
    recentCollections: recentCollections.take(8).toList(),
  );
}

List<StockAlert> alertsFor(List<StockItem> stock, DateTime day) {
  final alerts = <StockAlert>[];
  for (final item in stock) {
    if (item.expiresOn.year < 2099 && item.isExpiredOn(day)) {
      alerts.add(StockAlert(item: item, kind: StockAlertKind.expired));
    } else if (item.expiresOn.year < 2099 && item.isNearExpiryOn(day)) {
      alerts.add(StockAlert(item: item, kind: StockAlertKind.nearExpiry));
    }
    if (item.reorderLevel > 0 && item.isLowStock) {
      alerts.add(StockAlert(item: item, kind: StockAlertKind.lowStock));
    }
  }
  alerts.sort((a, b) {
    final rank = {
      StockAlertKind.expired: 0,
      StockAlertKind.nearExpiry: 1,
      StockAlertKind.lowStock: 2,
    };
    return rank[a.kind]!.compareTo(rank[b.kind]!);
  });
  return alerts;
}
