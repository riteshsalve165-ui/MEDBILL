# medbill_core

Shared Dart library for MedBill ERP.

This package holds the records every future app will share:

- bills / sales, including item lines, GST, payments, and outstanding amounts
- stock and stock alerts
- parties
- outstanding receivables
- collections
- purchase orders, shortage report, and sudden sales
- PIN authentication against the live mobile API

## Live ERP

`LiveErpClient` talks to:

- `POST /api/mobile/login`
- `GET /api/mobile/status`
- `GET /api/mobile/home`
- `GET /api/mobile/stock?q=`
- `GET /api/mobile/parties?q=`
- `GET /api/mobile/outstanding`
- `GET /api/mobile/sales`
- `POST /api/mobile/logout`

Default server URL: `http://10.147.42.82:5059`.

After login, every request sends `Authorization: Bearer <session>` and
`Content-Type: application/json`. The desktop `X-ERP-TOKEN` is not used.

`LiveErpRepository` implements live view. Save Bill, Payment, and Purchase
Order throw because those writes are not in the mobile API yet.

`SampleMedbillRepository` remains for tests.

## Auto purchase quantity

`suggested quantity = max(0, sold in the last 7 days + reorder level − quantity on hand)`
