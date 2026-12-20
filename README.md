# MedBill ERP

MedBill ERP is a set of native Android and iOS apps for a medical distribution
business. All apps will share one backend and the same bills, stock, accounts,
and collections.

This repository currently contains the first version of the **Owner** app only.
Billing, Salesman, Client, Stock checking, and Delivery apps are not started.

## Layout

```
apps/owner/              Flutter Owner app (Android + iOS)
packages/medbill_core/   Shared models, auth, and data contracts
```

Later apps should be added under `apps/` and depend on `packages/medbill_core`.
They must not keep a separate copy of business data.

## Data layer in this version

No backend exists yet. The Owner app uses sample, in-memory data from
`SampleMedbillRepository` and a local Owner login from `SampleOwnerAuth`.

That sample layer is documented in `packages/medbill_core`. When the shared
backend is ready, replace those two classes with network implementations of
`MedbillRepository` and `OwnerAuth`. Keep the interfaces so every app reads
the same records.

Demo Owner login:

- Username: `owner`
- Password: `MedBill@2026`

## Owner app (version 1)

- Owner login
- Dashboard with today's and recent sales, stock alerts, outstanding
  receivables, and collections
- Sales, Stock, Orders, and Accounts screens for the same figures
- Purchase orders: create a manual order, or auto-generate one from
  reorder level and recent sales
- Shortage report for items that are short or below reorder
- Sudden sales for items whose sales jumped today
- English mobile UI

## Auto purchase quantity

For each item:

`suggested quantity = max(0, sold in the last 7 days + reorder level − quantity on hand)`

The Orders screen shows the item, how much sold, and the suggested quantity.
Create auto purchase order turns those suggestions into a submitted sample
purchase order. There is still no backend; orders stay in memory.

Sudden sales: today sold at least 4 units, and either there were no sales in
the previous 6 days or today is at least twice that earlier daily average.

## Run the Owner app

Install [Flutter](https://docs.flutter.dev/get-started/install) 3.50 or newer.

```bash
# from the repository root
flutter pub get

cd apps/owner
flutter run
```

Useful targets:

```bash
flutter run -d android
flutter run -d ios          # macOS with Xcode
flutter test                # from apps/owner
```

From the repository root you can also run the shared package tests:

```bash
cd packages/medbill_core
dart test
```

## Verify

```bash
cd packages/medbill_core && dart test
cd apps/owner && flutter analyze && flutter test
```

iOS builds need a Mac with Xcode. Android builds need the Android SDK.
