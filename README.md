# PPDK Digital Learning Platform

**CKS221/CSE341 · Group 9 · Assignment 2 · USM**

PPDK learners practise matching letters, counting stars and sequencing handwashing steps. The Flutter interface targets landscape tablets and classroom displays, with a portrait layout for narrower screens.

[Team tracker and prompts](https://docs.google.com/document/d/1HMck6RGJYIiqTVP8u_Omu7eCeMuLG3ngYIueOoLkIZo/edit) · [Submission draft](https://docs.google.com/document/d/1Kf70iHT6VKMHsckvO8wvQV46BgkRo4-8Ez44LJLo5mk/edit) · [API contract and ownership](START-HERE.md)

## Which version should I run?

| Branch | What you can try |
| --- | --- |
| `main` | Starter with direct access to the three activities, session points and an Express health endpoint. Use this for a quick exercise preview. |
| [feature/ilham-integration](https://github.com/ahmadilham2005-gif/CKS221-PPDK-Learning-Platform/tree/feature/ilham-integration) | Phase 3 tablet interface, picture and PIN sign-in, staff sign-in, role routing, accessibility controls, lesson timing and automated tests. |

**Live sign-in needs the team API.** The starter server only exposes `GET /api/health`. The automated learner journey uses a simulated account. The regular app requires a working login endpoint and synthetic demo credentials.

## Quick start

Use Flutter and Node.js with npm. The team tested with Flutter 3.50.2 and Node.js 24. Run these commands from the repository root on `main` for a web preview.

```sh
cd client
flutter pub get
flutter test
flutter run -d chrome
```

In a second terminal, start from the repository root to check scoring and run the starter API.

```sh
cd server
npm install
npm test
npm start
```

Open [the local health endpoint](http://127.0.0.1:3000/api/health) and check for `{"ok":true}`.

## Test the latest tablet interface

From the repository root in a clean checkout, switch to the integration branch. Start a landscape Android emulator first.

```sh
git fetch origin
git switch feature/ilham-integration
git pull --ff-only
cd client
flutter pub get
flutter test
flutter devices
flutter test integration_test/tablet_test.dart -d emulator-5560
```

Replace `emulator-5560` with the ID shown by `flutter devices`. The test installs a test build. Use `flutter run -d emulator-5560` afterwards to restore the normal app. For API configuration, timing commands and the recording script, see the [integration client guide](https://github.com/ahmadilham2005-gif/CKS221-PPDK-Learning-Platform/blob/feature/ilham-integration/client/README.md).

The accessibility button opens large text, high contrast and reduced motion controls. Display preferences survive sign-out until the app closes. Practice points reset at sign-out. The lesson timer pauses when the app leaves the foreground.

## Phase 3 verification

Results for [4320d57](https://github.com/ahmadilham2005-gif/CKS221-PPDK-Learning-Platform/commit/4320d57) on 30 December 2026.

| Check | Observed result |
| --- | --- |
| Local tests | 16 Flutter tests and 3 Node.js scoring tests passed. |
| Android | 10 simulated learner journeys passed across two runs on a 10.1-inch 1280 × 800 emulator. The regular debug APK also built and launched. |
| Web | The web build succeeded. Automated Chrome checks stalled, so browser interaction remains unverified. |
| Feedback timing | 2 of 10 samples fell below 100 ms during concurrent builds. On repeat, 10 of 10 did, with a median of 54.57 ms and a maximum of 92.30 ms. |

Timing measures the interval from the answer handler to Flutter’s post-frame callback in debug mode. Screen presentation and audible feedback remain unmeasured. The team has not established a guaranteed response time.

The [GitHub Actions workflow](https://github.com/ahmadilham2005-gif/CKS221-PPDK-Learning-Platform/blob/feature/ilham-integration/.github/workflows/ppdk.yml) is on the integration branch. Check [Actions](https://github.com/ahmadilham2005-gif/CKS221-PPDK-Learning-Platform/actions) for hosted results.

## Integration handoffs

| Owner | Branch | Next check |
| --- | --- | --- |
| Arif | `feature/arif-api` | Connect PostgreSQL and verify login, role restrictions and duplicate prevention. |
| Aiman | `feature/aiman-sync` | Persist attempts in SQLite and replay each completion once after reconnecting. |
| Ammar | `feature/ammar-activities` | Connect final activities and spoken cues. |
| Aniq | `feature/aniq-reports` | Verify teacher reports against synced results. |
| Ilham | `feature/ilham-integration` | Integrate the modules and repeat the tablet and browser checks. |

Keep changes on the assigned branch and include test results with each pull request. Use synthetic learner data only. Keep credentials, tokens and local configuration out of Git and recordings.
