# ABG Purchase Approval

Flutter Android client for the **Purchase Approval API**. The UI is built with
the Kite admin-dashboard theme (`packages/kite_ui`): the same palette, cards,
buttons, inputs, sidebar, and spacing. It has no Supabase dependency, no demo
login, and no mock or placeholder data.

## Screens

| Screen | Content |
| --- | --- |
| Sign in | Username and password only. No domain field, sign-up, or password reset. |
| Dashboard | Real pending count, pending value, order lines, and the latest pending orders. |
| Pending Orders | Pull-to-refresh list of the orders assigned to the signed-in user. |
| Order Detail | Order header, item lines, and Approve / Reject with confirmation. |

The Windows domain is applied by the backend (`AUTH_DEFAULT_DOMAIN` in the
backend `.env`), so the app sends only `username` and `password`.

## Configuration

The API address is fixed when the APK is built. `lib/core/config.dart` defaults
to `http://127.0.0.1:8010`; pass your PC's address on the local network at build
time (the example below uses `192.168.1.100` — replace it with your own):

```powershell
flutter build apk --release `
  --dart-define=API_BASE_URL=http://192.168.1.100:8010 `
  --dart-define=CURRENCY=ETB
```

`CURRENCY` controls the currency label shown next to amounts. It defaults to
`ETB`.

## Requirements

- The phone and the PC must be on the same network, and the PC's address must
  match `API_BASE_URL`.
- The backend must be running on port `8010` and bind to `0.0.0.0`.
- Windows Firewall must allow the Python process on the active network profile.
- Cleartext HTTP is enabled for this local build (`usesCleartextTraffic`).

## Build

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --release `
  --dart-define=API_BASE_URL=http://192.168.1.100:8010 `
  --dart-define=CURRENCY=ETB
```

Output:

```text
build\app\outputs\flutter-apk\app-release.apk
```

## Install on a phone

With USB debugging enabled and the phone authorized:

```powershell
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

Or copy `app-release.apk` to the phone and open it, allowing installation from
unknown sources for the file manager.

## API endpoints used

| Action | Endpoint |
| --- | --- |
| Sign in | `POST /api/v1/auth/login` |
| Sign out | `POST /api/v1/auth/logout` |
| Pending orders | `GET /api/v1/approvals` |
| Order detail | `GET /api/v1/approvals/{order_no}` |
| Approve | `POST /api/v1/approvals/{order_no}/approve` |
| Reject | `POST /api/v1/approvals/{order_no}/reject` |

All requests use the bearer token returned by `/auth/login`. A `401` on an
authenticated request clears the stored token and returns to the sign-in screen.
