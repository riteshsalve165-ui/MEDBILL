# medbill_core

Shared Dart library for MedBill ERP.

This package holds the records every future app will share:

- bills / sales, including item lines, GST, payments, and outstanding amounts
- stock and stock alerts
- outstanding receivables
- collections
- purchase orders, shortage report, and sudden sales
- Owner and Billing authentication contracts

## Auto purchase quantity

`suggested quantity = max(0, sold in the last 7 days + reorder level − quantity on hand)`

## Data layer in version 1

No backend exists yet. Apps should depend on [MedbillRepository],
[OwnerAuth], and [BillingAuth]. This version implements those contracts with
sample, in-memory data:

- `SampleMedbillRepository`
- `SampleOwnerAuth`
- `SampleBillingAuth`

Bills and payments are the source of truth. Owner sales, receivables, and
collections are derived from those same records.

When the shared backend is ready, add a network implementation of the same
interfaces. Do not give each app its own copy of bills, stock, or accounts.

## Planned apps

| App | Status |
| --- | --- |
| Owner | First version in `apps/owner` |
| Billing | First version in `apps/billing` |
| Salesman | Not started |
| Client | Not started |
| Stock checking | Not started |
| Delivery | Not started |
