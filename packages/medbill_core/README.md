# medbill_core

Shared Dart library for MedBill ERP.

This package holds the records every future app will share:

- bills / sales, including item lines
- stock and stock alerts
- outstanding receivables
- collections
- purchase orders, shortage report, and sudden sales
- Owner authentication contract

## Auto purchase quantity

`suggested quantity = max(0, sold in the last 7 days + reorder level − quantity on hand)`

## Data layer in version 1

No backend exists yet. Apps should depend on [MedbillRepository] and
[OwnerAuth]. This version implements those contracts with sample, in-memory
data:

- `SampleMedbillRepository`
- `SampleOwnerAuth`

When the shared backend is ready, add a network implementation of the same
interfaces. Do not give each app its own copy of bills, stock, or accounts.

## Planned apps

| App | Status |
| --- | --- |
| Owner | First version in `apps/owner` |
| Billing | Not started |
| Salesman | Not started |
| Client | Not started |
| Stock checking | Not started |
| Delivery | Not started |
