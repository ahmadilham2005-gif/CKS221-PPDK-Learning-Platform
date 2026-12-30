# Android tablet verification • 30 December 2026

The debug APK ran on a dedicated **10.1-inch WXGA emulator** using real sign-in, Android SQLite, Express and a fresh PostgreSQL database. All accounts were synthetic. The evidence below comes from the installed app. Earlier Windows widget captures remain in the parent folder.

![Sun's expanded report after automatic upload](13-after.png)

## Build and device

- Source f15863fb7474a3d0f346e2aa092fc26a668ea838 in a detached worktree. Only the import in client/lib/main.dart changed there, from shared/reports.dart to features/teacher/reports.dart. The PR keeps Ilham's wiring and the shared adapter untouched.
- Flutter 3.50.2, Dart 3.14.2, Temurin 21.0.13.1, Gradle 9.5.0, AGP 9.3.1, compile SDK 36, build tools 36.0.0, NDK 28.2.13676358. After an automatic NDK install failed, installing the specified NDK directly resolved the build.
- Android 17, API 37, Google Play x86_64, 1280 × 800 at 160 dpi, WHPX. [Device checks](device.txt) and [Gradle output](gradle.txt).
- Node 24.22.1, Express 5.3.0, PostgreSQL 18.7. The local server used the repository demo, migration and seed. Credentials were generated for this run. No production data was used.
- APK size 159,729,385 bytes. SHA-256 of the saved APK and installed base.apk matched before the separate integration tests.

```text
d088dfb778ab2ce8543461250b9a94ddf9ceb16a16ead4d56d5e0fdf9b4eb881
```

From client, after the import switch and server setup in [INTEGRATION.md](../INTEGRATION.md), run the following on a dedicated emulator. Substitute the ID from flutter devices if needed.

```powershell
flutter pub get
flutter build apk --debug --no-pub --dart-define=API_BASE=http://10.0.2.2:3000/api
adb -s emulator-5574 install -t build/app/outputs/flutter-apk/app-debug.apk
adb -s emulator-5574 shell am start -W -n com.example.ppdk_learning/.MainActivity
```

Run the live journey first. The integration runner builds its own test APK, so keep a copy of the original debug APK outside the build directory.

## Live journey and evidence

| Step | Observation | Capture |
|---|---|---|
| 1 | Teacher1 signed in before any Class A completions. Class B already had a separate API-seeded record. | [Blank staff form](01-staff.png) · [Empty class](02-empty.png) |
| 2 | Signed in as child1. Completed Letter match, Count the stars and Wash your hands through emulator UI taps. | [Start](03-sun.png) · [10 points](04-literacy.png) · [20 points](05-numeracy.png) · [30 points](06-three.png) |
| 3 | Signed out and refreshed as teacher1. One learner, three attempts, 30 points and 35.965 s. | [Overview](07-overview.png) · [Sun details](08-breakdown.png) |
| 4 | Signed out and signed in as teacher2. Only Moon appeared with 10 points. | [Logout](09-logout.png) · [Class B](10-moon.png) |
| 5 | Signed in as Sun again. Enabled emulator airplane mode and disabled Wi-Fi and mobile data. Completed Literacy again. One pending item, unchanged connected teacher API and database. | [Pending](11-offline.png) |
| 6 | Restored connectivity without leaving the learner session. Automatic retry confirmed 40. Signed in as teacher1 and refreshed twice. | [Confirmed learner total](12-confirmed.png) · [Four attempts](13-after.png) |
| 7 | Stopped the disposable PostgreSQL instance while Express stayed up. Refresh cleared old data on 503. Restarted the database and tapped Retry. | [Unavailable](14-outage.png) · [Recovered](15-recovered.png) |
| 8 | Rotated the tablet. Enabled Large text, High contrast and Reduce motion. The cards wrapped into two columns and all three expanded rows remained readable. | [800 × 1280 portrait](16-portrait.png) |

## Reconciliation

A second authenticated teacher session on the host remained connected during the outage on the tablet. [API responses and grouped PostgreSQL results](api-sql.txt) are timestamped in UTC. Screenshots use local device time. The exported log excludes driver control messages. At all four checkpoints, each learner/activity row matched its SQL count, points and milliseconds. Class B stayed at one attempt, 10 points and 7,000 ms.

| Class A checkpoint | UTC | Attempts | Points | Duration |
|---|---|---:|---:|---:|
| Three activities | 15:18:27 | 3 | 30 | 35,965 ms |
| Fourth pending | 15:19:50 | 3 | 30 | 35,965 ms |
| Automatic sync | 15:20:08 | 4 | 40 | 43,633 ms |
| Repeated refresh | 15:20:34 | 4 | 40 | 43,633 ms |

Literacy changed from 15,769 to 23,437 ms. Numeracy stayed at 7,339 ms and Daily Living at 12,857 ms. Only the repeated Literacy activity added credit. The earlier host check separately replayed an identical attempt ID. No duplicate POST was deliberately injected into this emulator run.

## Automated checks

```powershell
flutter test --no-pub -r expanded -d emulator-5574 integration_test/tablet_test.dart
flutter analyze --no-pub --no-fatal-infos
flutter test --no-pub -r expanded --concurrency=1
```

- [Android integration](integration.txt) passed 2/2. The repository’s separate learner test uses injected authentication. All nine audio clips emitted playback completion events. Physical audibility and end-to-end latency were not measured.
- [Regression suite](suite.txt) passed 55/55 with the import switch, including 22 report tests. [Analysis](analysis.txt) returned 14 Material deprecation notices and one interpolation style notice, zero warnings and zero errors. Local paths and a synthetic auth fixture were removed from logs.
- The emulator run verifies the debug build. No physical tablet, release signing, clipboard round-trip or real learner performance was tested. No APK, database or temporary wiring is checked in.
