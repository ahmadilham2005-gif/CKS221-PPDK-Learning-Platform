# Integration for Ilham

The branch leaves client/lib/main.dart and client/lib/shared/reports.dart unchanged. The shipped app will continue to use the provisional page until the import is switched.

1. Review the feature branch against main. In a disposable checkout, open client/lib/main.dart and replace exactly one line.

```diff
-import 'shared/reports.dart';
+import 'features/teacher/reports.dart';
```

2. Keep the existing connected teacher condition, ReadingView logout callback and ReportsPage(baseUrl: apiBase, token: s.token). Do not route administrators or learners to this page. Keep the original shared file until integration review is complete.
3. No dependency, manifest, platform, scoring, database, queue or backend changes are needed. The client uses Flutter 3.50.2, Dart 3.14.2, SDK flutter_test and existing http 1.7.0. Host validation used Node 24.22.1, Express 5.3.0, pg 8.23.1, PostgreSQL 18.7, jsonwebtoken 9.0.3 and bcryptjs 3.0.3. SQLite FFI was already a test dependency.
4. Start the existing server following START-DEMO.md and server/ARIF.md. Use a fresh disposable local data directory, a loopback PostgreSQL instance and private process environment values. Do not record credential entry. On the Android-equipped workstation run from client:

```powershell
flutter pub get
flutter analyze
flutter test test/reports_test.dart
flutter test
flutter build apk --debug
flutter devices
flutter run -d <device-id> --dart-define=API_BASE=http://10.0.2.2:3000/api
```

Replace the device placeholder. Use http://127.0.0.1:3000/api for host tests. Use HTTPS remotely. Supply the /api suffix once. The module appends /teacher/reports and sends the current bearer authorization. The server decides teacher role and class scope.

## Acceptance sequence

[Android verification completed](android/README.md) on the API 37.0 Google Play x86_64 image. The debug build used NDK 28.2.13676358 and build tools 36.0.0. Install the NDK directly if the Gradle auto-install fails. Use these steps to repeat the checks.

1. At 1280 × 800 landscape and 160 dpi record the baseline in Class A. Sign in as Sun, complete the three activities, sign out and sign in as teacher1. Refresh and reconcile a delta of three attempts and 30 points with the API. Expand Sun, rotate and increase text size.
2. Ensure Moon has progress. Compare teacher1 and teacher2 after sign-out. Each must show only their own class. Check error states without displaying authorization headers.
3. With a second connected teacher session, disconnect only the learner. Complete one repeat. Refresh while pending, then reconnect, wait for confirmation and refresh twice. Expect no premature points and one 10-point increase. Verify the matching database attempt appears once.
4. Stop the disposable service, refresh, restore and retry. Confirm an old response cannot repopulate a signed-out session. Verify the clipboard only on an approved device and clear it afterwards.

## Implementation and test boundaries

ReportsPage owns layout and request lifetime. ReportService owns transport and maps failures. ClassReport validates the complete payload and sums each learner/activity aggregate once. Duplicate keys, inconsistent names and unknown activities are rejected. Missing activities show “No records”. No accuracy, mastery or enrolment estimate is inferred.

A request change clears the page and invalidates prior callbacks. Known expiry and 401/403 lock access. Server-side revocation becomes visible on the next request or resume. The optional CSV copy fetches fresh class totals without individual names or IDs. System clipboard contents can survive sign-out.

The host journey used a temporary import change and a test harness with separately mounted learner and teacher widgets. It captured lesson callbacks and submitted them through ProgressSync.configured with a temporary SQLite file. The learner transport threw an offline exception until restored. The teacher adapter forwarded authenticated GETs to real loopback HTTP. The harness used live login results with the existing callback, rather than typing into the form. It stopped and restarted the disposable database. The harness and all private runtime data are excluded from this handoff. For the separate Android run the APK used the original authentication and SQLite wiring with only the report import switched.
