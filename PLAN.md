# ABG Purchase Approval — Build Plan

## Goal

A Flutter Android app that looks and feels like the Kite admin dashboard
(theme, buttons, inputs, cards, sidebar) but is wired only to the existing
FastAPI Purchase Approval backend. No Supabase, no mock data, no placeholders.

## Product scope

| Item | Value |
| --- | --- |
| App name | ABG Purchase Approval |
| Android package | com.abg.purchaseapproval |
| APK output | Videos/abg-purchase-approval.apk |
| Flutter | 3.44.4 (installed stable) |
| Dart | 3.12.2 (installed stable) |
| Backend | http://192.168.1.100:8010 |
| Look | Kite: slate theme, Kite buttons, inputs, cards, sidebar |

## Screens

1. Login
   - Username and password only.
   - No domain field.
   - No create account, no forgot password, no demo login, no preview links.
   - Domain is supplied by the backend environment.

2. Dashboard
   - Real data only from the FastAPI:
     - pending order count
     - total pending value
     - signed-in identity
   - Short list of the latest pending orders.
   - Tap an order to open it.

3. Pending Orders
   - Full list from GET /api/v1/approvals.
   - Each row: order number, vendor, posting date, total, line count.
   - Pull to refresh.
   - Loading, empty, and error states.

4. Order Detail
   - Order header.
   - Item lines: item number, description, quantity, amount including VAT.
   - Approve and Reject buttons with confirmation.
   - Success and error feedback.
   - Refresh list after a successful action.

5. Logout
   - Clears the local token and returns to login.

## Backend API mapping

| App action | Endpoint |
| --- | --- |
| Sign in | POST /api/v1/auth/login |
| Sign out | POST /api/v1/auth/logout |
| Pending count | GET /api/v1/approvals/count |
| Pending orders | GET /api/v1/approvals |
| Order detail | GET /api/v1/approvals/{order_no} |
| Approve | POST /api/v1/approvals/{order_no}/approve |
| Reject | POST /api/v1/approvals/{order_no}/reject |

Response envelope: `{ "success": bool, "message": string, "data": ... }`.
Errors: `{ "success": false, "message": string, "error_code": string }`.

## Backend change required

Because login has no domain field:

- Add `AUTH_DEFAULT_DOMAIN=ABG` to `.env` and `.env.example`.
- Add `auth_default_domain` to settings.
- When the login request does not include a domain and the username is not
  already qualified, apply the configured default domain.
- Update tests, run pytest and Ruff, restart the backend.

## Flutter technical design

- Use the local `kite_ui` package copied from the Kite template for visual
  fidelity (theme tokens, KiteButton, KiteInput, KiteCard, KiteStat, KiteAlert,
  dialogs and toasts).
- Use the Kite slate theme.
- State: a small `AuthController` plus screen-local state. No Supabase, no
  Riverpod requirement, no go_router requirement.
- HTTP: `package:http`.
- Token storage: `flutter_secure_storage`.
- Approval API client parses the FastAPI envelope and maps error codes to
  readable messages.
- 401 responses clear the session and return to login.
- The API base URL is compile-time configurable with
  `--dart-define=API_BASE_URL=http://192.168.1.100:8010`, defaulting to that
  value for this local build.

## Android configuration

- `INTERNET` permission.
- Cleartext HTTP allowed for the local backend.
- Release build signed with the debug key for this first APK.
- App label: ABG Purchase Approval.

## Deliverables

1. Updated FastAPI backend with default-domain login support.
2. Flutter project at `Videos/abg-purchase-approval`.
3. Release APK at `Videos/abg-purchase-approval.apk`.
4. Build and setup notes in the project README.

## Acceptance checks

- Login with a real username/password reaches the dashboard.
- Dashboard numbers match the backend.
- Pending list shows the caller's orders.
- Opening an order shows its item lines.
- Approve and Reject call the backend and refresh the list.
- Session expiry returns the user to login.
- No mock, demo, or placeholder data anywhere in the app.
- APK installs and runs on an Android phone on the company network.

## Implementation status

- Backend default-domain login is implemented, tested, and running on port 8010.
- The Flutter app is implemented at `Videos/abg-purchase-approval`.
- `flutter analyze` reports no issues.
- `flutter test` passes.
- Release APK is built for a physical phone with:
  - `API_BASE_URL=http://192.168.1.100:8010`
  - `CURRENCY=ETB`
- APK output: `Videos/abg-purchase-approval.apk`.
- The copied `kite_ui` package pins `intl` to `^0.20.2` so it resolves against
  Flutter 3.44.4 / Dart 3.12.2 (the template's `^0.20.3` requires a newer SDK).
- The phone must be on the same WiFi as the PC, and the backend must be running.
