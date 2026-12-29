# PPDK Learning • Android sign-in

Run the Express API with PostgreSQL on the development machine. The starter health endpoint alone cannot authenticate users. Use synthetic demo accounts only.

From client, run `flutter pub get` and `flutter test`. For an Android emulator use

```
flutter run --dart-define=API_BASE=http://10.0.2.2:3000/api --dart-define=SUN_USER=child1 --dart-define=MOON_USER=child2
```

Change the two usernames to match the seed. The username is also editable. Never supply passwords or tokens as build arguments. Use an HTTPS API_BASE for deployment. Local HTTP is intended only for debug development.

The login endpoint must return non-empty string userId and token with role child, teacher or admin. Sessions are held in memory. Signing out discards the lesson and session. Server role checks remain mandatory.

Staff reports and persistent points are pending integration. The widget tests simulate the login API and do not verify database credentials.

## Tablet and web checks

Wide layouts start at 900 logical pixels with standard text sizes. Enlarged text can switch the form back to a single column. No orientation lock is required.

- Run `flutter test` for the full widget suite.
- Run `flutter test --platform chrome test/tablet_test.dart` to check the layout in Chrome.
- Start a landscape tablet with `flutter emulators --launch PPDK_Tablet` on the integration laptop. Use `flutter devices` to find the current ID. Run `flutter test integration_test/tablet_test.dart -d <device-id>` on a disposable emulator.
- For the real app use `flutter run -d <device-id>` or `flutter run -d chrome`. Browser access requires the API to allow the web origin.

The test injects a synthetic child session, checks picture and PIN placement, opens counting, answers two questions and signs out. The widget tests also change from landscape to portrait mid-lesson. These tests do not exercise live authentication, storage or network sync.

## Phase 3 demonstration • suggested 75 seconds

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
