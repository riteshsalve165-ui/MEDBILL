/// Shared MedBill ERP domain layer.
///
/// Every MedBill app (Owner, Billing, Salesman, Client, Stock checking,
/// Delivery) should depend on this package for models, authentication, and
/// the [MedbillRepository] contract. Owner and Billing read the live ERP
/// through [LiveErpClient] and [LiveErpRepository].
library;

export 'src/auth/billing_auth.dart';
export 'src/auth/demo_credentials.dart';
export 'src/auth/live_erp_auth.dart';
export 'src/auth/owner_auth.dart';
export 'src/auth/pin_auth.dart';
export 'src/billing/bill_math.dart';
export 'src/data/live_erp_repository.dart';
export 'src/data/medbill_repository.dart';
export 'src/data/sample_medbill_repository.dart';
export 'src/erp/json_read.dart';
export 'src/erp/live_erp_client.dart';
export 'src/erp/live_erp_config.dart';
export 'src/erp/live_erp_mapper.dart';
export 'src/format/dates.dart';
export 'src/format/money.dart';
export 'src/models/bill.dart';
export 'src/models/billing_session.dart';
export 'src/models/collection.dart';
export 'src/models/dashboard_snapshot.dart';
export 'src/models/erp_status.dart';
export 'src/models/owner_session.dart';
export 'src/models/party.dart';
export 'src/models/purchase_order.dart';
export 'src/models/receivable.dart';
export 'src/models/sale.dart';
export 'src/models/stock_item.dart';
export 'src/purchasing/purchasing_math.dart';
