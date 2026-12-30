# PPDK Digital Learning Platform

**CKS221/CSE341 · Group 9 · Assignment 2 · USM**

PPDK learners practise matching letters, counting stars and sequencing handwashing steps. The Flutter interface targets landscape tablets and classroom displays, with a portrait layout for narrower screens.

[Team tracker and prompts](https://docs.google.com/document/d/1HMck6RGJYIiqTVP8u_Omu7eCeMuLG3ngYIueOoLkIZo/edit) · [Submission draft](https://docs.google.com/document/d/1Kf70iHT6VKMHsckvO8wvQV46BgkRo4-8Ez44LJLo5mk/edit) · [API contract and ownership](START-HERE.md)

## What learners see

Choose **Sun** or **Moon**, then sign in with a PIN. The sky-blue dashboard uses three labelled cards so learners can find an activity by its icon, name or colour.

| Activity | Card | Task |
| --- | --- | --- |
| Letter match | Lavender book | Match two pictures to their starting letters. |
| Count the stars | Yellow star | Count two groups of stars. |
| Wash your hands | Aqua water drop | Put four handwashing steps in order. |

Each completed exercise earns **10 points**. A wrong answer keeps the question on screen for another try. Use **Replay** to hear a prompt again or the speaker button to mute it. **Display settings** offers large text, high contrast and reduced motion. High contrast keeps the Sun and Moon labels and replaces the illustrations with simple icons.

## Run the integrated Android prototype

Use `main` and follow [START-DEMO.md](START-DEMO.md) to start the local Express and PostgreSQL service with private synthetic credentials. Run the Flutter client on the landscape tablet emulator. The browser is a preview and does not use the Android queue.

After starting the backend, open a terminal in `client/`. Replace `emulator-5570` with the Android device ID shown by `flutter devices`.

```sh
flutter pub get
flutter devices
flutter run -d emulator-5570 --dart-define=API_BASE=http://10.0.2.2:3000/api
```

The demonstration target is a 1280 × 800 landscape Android tablet at 160 dpi. Use `http://127.0.0.1:3000/api` for a local host preview and HTTPS for remote deployments.

## Team contributions

| Module | Implementation |
| --- | --- |
| Sign-in and role routing | Ilham's session gate and accessible display controls |
| Activities | Ammar's three exercises, bundled prompts and visual feedback |
| Progress | Aiman's per-learner SQLite queue and retry manager, connected to session and confirmed totals |
| Backend | Arif's Express API, PostgreSQL migration, JWT role checks and duplicate protection |
| Teacher reports | Aniq's class dashboard, individual progress, refresh and anonymous class totals copied as CSV |

The Android app stores each completed attempt before upload. Signing out stops retries for the active session. After an offline restart, authenticate again when online to resume uploads. The first login after upgrading imports that learner's queued attempts from the earlier integration build. Session points reset at logout. The official balance appears after a verified progress response.

## Verify offline progress

1. Sign in online and finish an exercise. Note the confirmed total.
2. Enable airplane mode and complete one more exercise. Check that session points increase by 10 and one submission is pending.
3. Reconnect without signing out. Wait for the pending count to clear and confirm that the server total increases by 10 exactly once.
4. Sign out, use **Staff sign-in** for the learner’s teacher, refresh **Class progress** and expand the learner’s row. Check the attempt count, points and learning time.

## Regression checks

From `client`, run `flutter pub get`, `flutter analyze --no-fatal-infos`, `flutter test` and `flutter build apk --debug`. Run `flutter test integration_test/tablet_test.dart -d emulator-5570` with the actual tablet ID. This journey uses a test login. Check live synchronization separately using the demo guide. From the repository root, run `server/verify.ps1` on Windows with PostgreSQL 18 for the disposable database tests.

The [UI revision](https://github.com/ahmadilham2005-gif/CKS221-PPDK-Learning-Platform/commit/2f9a550ce1276751aa6693dd8173692f5a599c4b) passed 57 Flutter tests, including the [tablet profile contrast test](client/test/widget_test.dart). Analysis reported 16 informational notices, zero warnings and zero errors. The debug APK built and launched on the Android emulator.

[Earlier report and sync evidence](evidence/aniq/TEST-RESULTS.md) covers the previous interface. Live end-to-end sync on the redesigned build, audible emulator playback, physical-device testing and sub-100 ms feedback remain unverified.

Keep changes on assigned branches and include test results with each pull request. Use synthetic learner data only. Keep credentials, tokens and local configuration out of Git and recordings.

