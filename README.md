# MedBill ERP

MedBill ERP is a set of native Android and iOS apps for a medical distribution
business. The Owner app reads the live ERP over the mobile HTTP API.

This repository currently contains the Owner app. Billing, Salesman, Client,
Stock checking, and Delivery apps are later work.

## Layout

```
apps/owner/              Flutter Owner app (Android + iOS)
packages/medbill_core/   Shared models, PIN login, and live ERP access
```

Later apps should be added under `apps/` and depend on `packages/medbill_core`.
They must not keep a separate copy of business data.

## Live ERP connection

The Owner app signs in with the ERP PIN. The phone and the ERP PC must be on
the same WiFi.

- Default server URL: `http://10.147.42.82:5059`
- Firm: `RITESH PHARMA`
- Login: `POST /api/mobile/login` with `{"pin":"..."}`
- After login, requests send `Authorization: Bearer <session>` and
  `Content-Type: application/json`
- Live reads: status, home, stock, parties, outstanding, sales
- Sign out: `POST /api/mobile/logout`

The user can change the Server URL on the login screen. Port 5058 is not used.
The desktop `X-ERP-TOKEN` is not stored in the app.

This first live version is view-only. Purchase Order save is not in the mobile
API yet. That action stays unavailable and is marked as not saved to ERP.

## Owner app

- ERP PIN login and Server URL
- Dashboard, Sales, Stock, Orders, and Accounts from the live ERP
- Shortage, sudden sales, and suggested quantities are computed from live
  stock and sales when those records include item lines
- Purchase Order save is unavailable until the mobile API supports it

## Run the app

Install [Flutter](https://docs.flutter.dev/get-started/install) 3.50 or newer.

```bash
# from the repository root
flutter pub get

cd apps/owner
flutter run
```

## Verify

```bash
cd packages/medbill_core && dart test
cd apps/owner && flutter analyze && flutter test
```

iOS builds need a Mac with Xcode. Android builds need the Android SDK and
allow HTTP cleartext to the local ERP.
