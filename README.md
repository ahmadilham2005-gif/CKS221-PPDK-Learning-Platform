# PPDK Digital Learning Platform

**CKS221/CSE341 · Group 9 · Assignment 2 · USM**

PPDK learners practise matching letters, counting stars and sequencing handwashing steps. The Flutter interface targets landscape tablets and classroom displays, with a portrait layout for narrower screens.

[Team tracker and prompts](https://docs.google.com/document/d/1HMck6RGJYIiqTVP8u_Omu7eCeMuLG3ngYIueOoLkIZo/edit) · [Submission draft](https://docs.google.com/document/d/1Kf70iHT6VKMHsckvO8wvQV46BgkRo4-8Ez44LJLo5mk/edit) · [API contract and ownership](START-HERE.md)

## Run the integrated Android prototype

Use `main` and follow [START-DEMO.md](START-DEMO.md) to start the local Express and PostgreSQL service with private synthetic credentials. Run the Flutter client on the landscape tablet emulator. The browser is a preview and does not use the Android queue.

| Module | Implementation |
| --- | --- |
| Sign-in and role routing | Ilham's session gate and accessible display controls |
| Activities | Ammar's three exercises, bundled prompts and visual feedback |
| Progress | Aiman's per-learner SQLite queue and retry manager, connected to session and confirmed totals |
| Backend | Arif's Express API, PostgreSQL migration, JWT role checks and duplicate protection |
| Teacher reports | Aniq's class dashboard, individual progress, refresh and anonymous class totals copied as CSV |

The Android app stores each completed attempt before upload. Signing out stops retries for the active session. After an offline restart, authenticate again when online to resume uploads. The first login after upgrading imports that learner's queued attempts from the earlier integration build. Session points reset at logout. The official balance appears after a verified progress response.

## Regression checks

From `client`, run `flutter pub get`, `flutter analyze --no-fatal-infos`, `flutter test` and `flutter build apk --debug`. Run `flutter test integration_test/tablet_test.dart -d emulator-5560` with the actual tablet ID. This journey uses a test login. Check live synchronization separately using the demo guide. From the repository root, run `server/verify.ps1` on Windows with PostgreSQL 18 for the disposable database tests.

Keep changes on assigned branches and include test results with each pull request. Use synthetic learner data only. Keep credentials, tokens and local configuration out of Git and recordings.
