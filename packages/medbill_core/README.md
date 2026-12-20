# medbill_core

Shared Dart library for MedBill ERP.

This package holds the records every future app will share:

- bills / sales
- stock and stock alerts
- outstanding receivables
- collections
- Owner authentication contract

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
