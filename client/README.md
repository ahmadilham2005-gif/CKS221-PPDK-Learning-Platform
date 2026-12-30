# PPDK Learning • Android sign-in

Run the Express API with PostgreSQL on the development machine. The starter health endpoint alone cannot authenticate users. Use synthetic demo accounts only.

From client, run `flutter pub get` and `flutter test`. For an Android emulator use

```
flutter run --dart-define=API_BASE=http://10.0.2.2:3000/api --dart-define=SUN_USER=child1 --dart-define=MOON_USER=child2
```

Change the two usernames to match the seed. The username is also editable. Never supply passwords or tokens as build arguments. Use an HTTPS API_BASE for deployment. Local HTTP is intended only for debug development.

The login endpoint must return non-empty string userId and token with role child, teacher or admin. Sessions are held in memory. Signing out discards the lesson and session. Server role checks remain mandatory.

Android uses Aiman's SQLite queue for authenticated learners. Authenticated teachers use features/teacher/reports.dart. The CSV action copies class totals without learner names or identifiers. See ../START-DEMO.md for live setup. The widget tests simulate the login API and do not verify database credentials.

## Tablet and web checks

Wide layouts start at 900 logical pixels with standard text sizes. Enlarged text can switch the form back to a single column. No orientation lock is required.

- Run `flutter test` for the full widget suite.
- Run `flutter test --platform chrome test/tablet_test.dart` to check the layout in Chrome.
- Start a landscape tablet with `flutter emulators --launch PPDK_Tablet` on the integration laptop. Use `flutter devices` to find the current ID. Run `flutter test integration_test/tablet_test.dart -d <device-id>` on a disposable emulator.
- For the real app use `flutter run -d <device-id>` or `flutter run -d chrome`. Browser access requires the API to allow the web origin.

The test injects a synthetic child session, checks picture and PIN placement, opens counting, answers two questions and signs out. The widget tests also change from landscape to portrait mid-lesson. These tests do not exercise live authentication, storage or network sync.

## Historical Phase 3 demonstration • suggested 75 seconds

Use synthetic credentials. Record the screen in landscape. Keep the PIN hidden and leave tokens and student data out of the video.

1. **0–15 seconds.** Select Sun and show the check mark. Open the accessibility icon, increase text size, turn on high contrast and reduce motion. Show that the settings also apply after login.
2. **15–35 seconds.** Open counting. Choose an incorrect answer, show the retry cue, then count correctly. On step two, change a display option and return to the same question. Explain that the learner can adjust the screen without restarting.
3. **35–50 seconds.** Complete the lesson. Point out the session reward. Sign out and select Moon. Show a fresh session with zero points. This checks the local display. Arif must demonstrate API access restrictions separately.
4. **50–65 seconds.** Show the test results and the measurement limitations below. Describe the difference between local rendering and network requests.
5. **65–75 seconds.** Hand over to the owner of offline sync. Until integration, label points as practice only. Do not claim they were saved.

### Evidence to capture

- A landscape picture picker and high-contrast activity screen, both showing the entire viewport.
- A before/after pair showing the same step across a display change.
- A fresh learner session and the test summary with the tested commit.
- Use the automated flow only as test evidence. It injects a synthetic login. The real login requires the backend.

### Feedback timing

Run from client on a disposable tablet emulator with the current device ID.

```
flutter test -d emulator-5560 --dart-define=PPDK_TIMING=true --dart-define=TRIALS=5 -r expanded integration_test/tablet_test.dart
```

The opt-in stopwatch starts inside the answer handler and ends at the Flutter post-frame callback. It excludes input dispatch, final pixel presentation and audio onset. This is a debug diagnostic. Use a physical tablet in profile mode and independent audio/visual recording before claiming the full response target.

On the 1280 x 800 Android 37 emulator with concurrent builds, all five journeys passed. The ten intervals in milliseconds were 223.235, 293.057, 102.976, 161.585, 226.269, 147.486, 177.239, 97.517, 46.202 and 102.226. Only two were below 100 ms.

In the repeat with competing builds finished, five journeys passed. The ten intervals were 69.005, 55.643, 67.497, 50.552, 92.301, 43.753, 56.733, 42.062, 53.490 and 43.052 ms. Median 54.57 ms, maximum 92.301 ms. All ten were below 100 ms in this run. The result varied across runs and does not establish a guaranteed latency.

Display preferences last until the app restarts. Large text sets a minimum scale of 125% and respects larger system settings. High contrast switches the activity cards to black and white. Reduced motion suppresses button splashes and transitions. The display choices remain on the shared tablet after logout, while the local lesson and reward state are discarded.

## Historical Phase 4 readiness, 30 December 2026

18 Flutter tests and 3 Node scoring tests passed. Flutter analysis reported eight informational notices. The standard Flutter Chrome runner stalled during startup, including with WebAssembly. The compiled web app passed a separate headless Chrome check using a simulated login. The test serves the local build through Playwright request interception and blocks external requests.

Run from the repository root in PowerShell with Chrome installed. The temporary dependency stays outside both application projects.

~~~powershell
Push-Location client
flutter test
flutter build web --no-wasm-dry-run --no-web-resources-cdn
Pop-Location
npm.cmd install --prefix "$env:TEMP\ppdk4-smoke" --ignore-scripts playwright-core@1.66.1
$env:NODE_PATH = "$env:TEMP\ppdk4-smoke\node_modules"
node client/tool/chrome_smoke.cjs
~~~

The test uses an isolated browser context. It selects Sun at 1280 x 800, submits a synthetic PIN, retries a wrong answer, rotates to 800 x 1280 during counting, checks the 10-point session score and signs out. It cannot verify actual authentication or database writes.

### Integration order and acceptance checks

1. Arif. Verify synthetic login, invalid credentials, expired tokens and child access restrictions against the live test API. Replay one attempt ID and verify one database row.
2. Ammar. Register assets and cues. Replay and mute each activity on Android. Check all three exercises with large text. Measure audible onset separately from drawing.
3. Aiman. Connect the recorder per signed-in learner and dispose it at logout. Complete offline, restart, reconnect and check one credit. Switch learners and verify queue isolation. Session points are local. The confirmed total only appears after a numeric response. Queued this session counts queue events, not the current backlog.
4. Aniq. Replace the staff placeholder and verify teacher scope, refresh, empty and expired states. Match totals to the replayed row. Check admin routing separately.
5. Ilham. Repeat Android and browser journeys on the combined branch. Record the commit, device, observed results and limitations. Capture the live demo only after replacing simulated dependencies. Keep tokens and credentials off screen.
