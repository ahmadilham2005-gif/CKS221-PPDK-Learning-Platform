# Group 9 • PPDK Assignment 2
30 December 2026 | Android integration review | CKS221 / CSE341

Run this guide from main. START-HERE.md records the original assignment contract. The screenshot index refers to the earlier QA evidence package.

## What was integrated

- Ilham's feature/ilham-integration started at 3fb0c60. Arif's Tablet v2 handoff was integrated at 288204a (same server source and migration as v4, plus tablet tooling). Original proof files were kept outside the source snapshot.
- Ammar's player and nine WAVs came from integration/ammar-activities, cbe9de2 and 26529ff, merged locally as d1cf81b.
- 11fa206 connects authenticated Android learners and teachers. c2cee29 removes a redundant manifest permission. Live UI evidence precedes this manifest cleanup. The test suite ran with the same Dart logic.
- Main combines PR #1 (Aiman, a9c088b) with the Android prototype (181c20a). The child session uses core/sync/progress_sync.dart and core/local_storage/attempt_queue.dart. The earlier shared queue implementation has been removed.
- Existing g9_queue.db records are imported for the matching API and learner with their UUIDs intact. For teacher1, open the class overview, expand Sun, refresh and use Copy class totals as CSV. See evidence/aniq/android/ for Aniq's recorded scenarios. The fixed API returns official balances only after progress acknowledgements.
- Android is the persistence target. Web is a preview. Start the API before signing in.

## Run on Windows

Use the extracted ppdk folder or your checkout. Run PowerShell from that folder. Use only synthetic accounts and a fresh LOCALAPPDATA directory for the demonstration. Choose the same database passphrase on subsequent runs. Use different private credentials for each role. Keep the API terminal open. Stop with Ctrl+C.

~~~powershell
Set-Location server
npm.cmd ci --ignore-scripts --no-fund --no-audit
$env:LOCALAPPDATA = Join-Path $HOME 'PPDK-G9-Classroom'
function Set-PrivateDemoValue([string]$Name) {
  $v = Read-Host $Name -AsSecureString
  [Environment]::SetEnvironmentVariable($Name, [Net.NetworkCredential]::new('', $v).Password, 'Process')
}
# Database passphrase 12–100 ASCII characters, four-digit PINs, staff passwords 12–72 ASCII characters
foreach ($key in 'PPDK_DEMO_DB_PASSWORD','SUN_PIN','MOON_PIN','TEACHER_PASSWORD','SECOND_TEACHER_PASSWORD','ADMIN_PASSWORD') {
  Set-PrivateDemoValue $key
}
node demo.js
~~~

Close that PowerShell session after stopping. The launcher creates an isolated PostgreSQL 18 cluster on loopback port 55494 and Express on port 3000. It rotates the signing key at startup, so sign in again after restarting the server. No database, passwords or JWTs are in the handoff. Sun = child1, Moon = child2, teacher1 = class A, teacher2 = class B, admin1 = administrator. Use Staff sign-in for teachers.

In a second PowerShell terminal from the project root, start PPDK_Tablet in Android Studio if needed. Confirm the device ID with flutter devices. The QA target was emulator-5560 at 1280 × 800, 160 dpi, landscape. Choose the 10.1-inch WXGA profile for a new AVD. The tested laptop's AVD name differs from Arif's PPDK_Tablet_10_1. Physical diagonal was not measured.

~~~powershell
Set-Location client
flutter pub get
flutter devices
flutter run -d emulator-5560 --dart-define=API_BASE=http://10.0.2.2:3000/api
~~~

Host default http://127.0.0.1:3000/api. Remote deployments require HTTPS. The debug build is for local demonstration only. Keep secrets out of dart-define, source and recordings. To repeat backend tests run server/verify.ps1 from the root in a fresh PowerShell session. From client run flutter analyze, flutter test, flutter test integration_test/tablet_test.dart -d emulator-5560 and flutter build apk --debug. The integration runner can replace the installed app. Finish by installing the normal debug build.

## Evidence and quality from the earlier integration build

- Accessibility and usability (D1, D5, D8). Picture login, large targets, retry and praise, contrast and motion settings, replay and mute. Look at login, letters, retry, right, wash and contrast. Widget tests cover rotation, scaling and touch guidelines. No independent usability study or WCAG certification.
- Modularity (D3, D4). Inspect client/lib/features/activities/learning_activity.dart and client/test/activities_test.dart. A fourth shape exercise runs through the player in tests without extending the server scoring contract.
- Offline reliability and integrity (D2, D7). Each completion is saved first with a UUID in Android SQLite and removed only after a matching response. A bounded retry timer and resume flush use the same ID. In host.log totals rose from 10 to 20 to 30. An API outage produced one pending attempt. After force-stop and offline relaunch a read-only SQLite check found one queued and zero rejected. Login is online-only. After database restart, signing in as Moon left Sun at 30. Signing in as Sun uploaded it once to 40. Airplane mode during a fifth attempt left one pending, then connection recovery automatically produced 50. Compare pending, restart, moon, restored, flight, online and refresh. The final database query returned five distinct IDs and five rows. Separate backend replay tests returned one row for concurrent duplicate submissions.
- Security and privacy (D6, D7, D8). Wrong PIN rejected, teacher and child views separated, class scope enforced. See wrong, teacher, down, invalid and logout. Restarting the API invalidated the old teacher token. HTTP tests also explicitly use expired and invalid tokens. No learner screen was tested through a natural 30-minute expiration. SQLite holds attempts without JWTs or passwords. No remote deployment security audit.
- Audio (D5). Android playback completion events for nine clips. Physical audibility and end-to-end latency were not measured. No sub-100 ms claim.

## Main regression

Nine backend checks and 33 Flutter tests passed, including the seven original sync tests and a migration test. A separate live Android run started with an unsent attempt on the previous APK. After installing the merged APK over it, Moon uploaded nothing and Sun received 10 confirmed points. The next lesson synced automatically after airplane mode. A third attempt survived force-stop and offline restart, then synced after online sign-in. PostgreSQL ended with three unique attempts and 30 points. Login requires connectivity. Analysis reported 12 informational Material deprecations.

## Earlier integration regression and versions

Windows • Node 24.22.1 • npm 11.19.1 • PostgreSQL 18.6 • Express 5.3.0 • pg 8.23.1 • jsonwebtoken 9.0.3 • bcryptjs 3.0.3 • Flutter 3.50.2 • Dart 3.14.2 • audioplayers 6.8.1 • http 1.7.0 • sqflite 2.4.8 • uuid 4.7.0. See lockfiles for transitive packages. These are the laptop versions. Arif used different Node and npm versions.

9/9 backend checks, 25/25 Flutter tests and 2/2 Android integration tests passed. The automated tablet journey uses a test login. The screenshots and host queries are from a separate live API run. Pub get and debug build succeeded. Strict flutter analyze exited 1 for 12 informational Material import deprecations, no warnings or errors. Logs are excerpts with local paths and sensitive output omitted. Evidence filenames stars and num capture confirmed 10 and 20 respectively. The living image captures the counting retry. See the numbered screenshot index for presentation order.

## Three-minute demonstration

- 0:00–0:25 Ilham shows picture sign-in, a rejected PIN and accessibility controls. Keep credentials off camera.
- 0:25–1:05 Ammar shows A for apple and B for ball, counts 2 then 3 stars, and selects Wet hands, Soap, Rinse, Dry. Show retry, replay and the fourth exercise test.
- 1:05–1:45 Show airplane mode during a repeat lesson, pending count and unchanged official score. Restore connectivity without signing out. Show automatic confirmation. Use recorded restart evidence if time is short.
- 1:45–2:15 Arif shows the duplicate replay result, child 403 and teacher 200 in the filtered test log. Explain why session and server points differ.
- 2:15–2:45 Switch to teacher1, refresh and reconcile the three rows with the confirmed total. Use a clean database for the demo or note the starting balance.
- 2:45–3:00 Summarize D1/D5/D8, D4, D2/D7 and D6 with the evidence just shown. Name owners according to verified contributions.

## Screenshot index

1. proof/login.png
2. proof/wrong.png
3. proof/home.png
4. proof/letters.png
5. proof/retry.png
6. proof/right.png
7. proof/stars.png
8. proof/living.png
9. proof/num.png
10. proof/wash.png
11. proof/30.png
12. proof/pending.png
13. proof/restart.png
14. proof/moon.png
15. proof/restored.png
16. proof/contrast.png
17. proof/flight.png
18. proof/online.png
19. proof/teacher.png
20. proof/refresh.png
21. proof/down.png
22. proof/invalid.png
23. proof/logout.png
