# emflo HRMS — mobile app (Flutter)

Employee and manager app for emflo HRMS, built with Flutter for iOS and Android.
It talks to the same backend as the web front end (`HRMS-frontend-internal`):
`https://hrms-backend-internal.onrender.com`.

## What is in the app

| Tab | Screen | What it does |
| --- | --- | --- |
| Home | `DashboardScreen` | Greeting, today's attendance with check in / check out, leave balance cards, pending approvals count, next holiday |
| Attendance | `AttendanceScreen` | Monthly summary (present, payable, paid leave, late) and the daily log |
| Leave | `LeaveScreen` | Leave balances, my requests with status, cancel a pending request, apply for leave (`LeaveApplyScreen`) |
| Payslips | `PayslipsScreen` | Salary register rows for the signed-in employee with a detail view (gross, deductions, PF, ESI, PT, TDS, net) |
| More | `MoreScreen` | Profile, team approvals (`ApprovalsScreen`), my team (`TeamScreen`), holidays, sign out |

The approvals and team entries appear for manager / admin roles; the approvals
entry hides itself when the backend answers 403/404 (no approval engine access).

## API calls

| Action | Method and path | Source in the web app |
| --- | --- | --- |
| Sign in | `POST /api/auth/login` | `src/utils/authService.ts` |
| Tenant data | `GET /api/v1/sync/bundle?tenant=<slug>` | `src/services/apiService.ts` |
| Check in | `POST /api/v1/attendance/check-in` | `src/services/apiService.ts` |
| Check out | `POST /api/v1/attendance/check-out` | `src/services/apiService.ts` |
| Apply leave | `POST /api/leaves/requests` | `src/components/ess/EssLeaveAbsence.tsx` |
| Cancel leave | `POST /api/leaves/ess/requests/:id/cancel` | `src/components/ess/EssLeaveAbsence.tsx` |
| Pending approvals | `GET /api/v1/approvals/pending` | `src/services/hierarchyApprovalService.ts` |
| Approve / reject | `POST /api/v1/approvals/:id/actions` | `src/services/hierarchyApprovalService.ts` |

Every request carries `Authorization: Bearer <token>` and `X-Tenant-Slug: <slug>`,
the same headers `apiFetch` sends on the web.

## Project layout

```
lib/
  main.dart                 app entry, Provider<AppState>
  app.dart                  MaterialApp, splash, login vs shell switch
  theme.dart                brand colours (#034BAD) and shared theme
  core/
    api_client.dart         HTTP client + ApiException + envelope handling
    json_utils.dart         defensive JSON readers
    formatters.dart         ₹ formatting, date / month labels
    session_store.dart      token + user persisted with shared_preferences
  models/models.dart        AppUser, Employee, AttendanceRecord, LeaveRequest,
                            LeaveBalance, SalaryRow, PendingApproval, Holiday
  services/hrms_service.dart  the endpoint calls above
  state/app_state.dart      ChangeNotifier: session, sync bundle, write actions
  screens/                  login, dashboard, attendance, leave (+ apply),
                            payslips, approvals, team, more, profile
  widgets/common.dart       SectionCard, StatusPill, EmptyState, InitialsAvatar
test/                       unit tests for models, formatters and the API service
```

## Run it

```bash
flutter pub get
flutter run            # pick a simulator / emulator / device
```

The backend URL defaults to `https://hrms-backend-internal.onrender.com`
(`ApiClient.defaultBaseUrl`). Point the app at another backend by changing that
constant or setting `api.baseUrl` before sign-in.

## Build

The iOS build needs macOS with Xcode, or a cloud macOS runner (Codemagic, or
GitHub Actions with `macos-latest`):

```bash
flutter build ipa --release        # needs a signing team + provisioning profile
flutter build appbundle --release  # Android
```

Bundle identifiers: `com.coreenact.hrms_mobile` (Android),
`com.coreenact.hrmsMobile` (iOS).

## Checks

```bash
flutter analyze
flutter test
```

## Not in this first cut

- Push notifications (approval / leave status updates)
- Punch selfie upload and geofence checks (`/api/v1/attendance/selfie` exists on the web)
- Payslip PDF download (the web generates a watermarked PDF)
- Offline caching — the app fetches the bundle on launch and on pull to refresh
- Forgot-password / change-password flows
