# Group 9 • Teacher dashboard evidence

[Results and test matrix](TEST-RESULTS.md) · [Ilham’s integration steps](INTEGRATION.md) · [Submission draft and demo](CONTRIBUTION.md)

## Android emulator • installed APK

[Open the verified Android journey](android/README.md) for 16 device captures, the build fingerprint, API and SQL comparisons and the Android integration log. The previous SDK blocker is resolved.

## Earlier Windows host screenshot captions

The first eight images are actual Flutter host renders at 1280 × 800, pixel ratio 1, with Roboto and Material Icons loaded for capture. The temporary host harness connected the teacher page to the running API. The blank form was captured before login. Authenticated sessions were supplied to the existing sign-in callback. These earlier images are separate from the Android run above.

| Capture | What to point out |
|---|---|
| [Staff sign-in](screens/10-live-staff.png) | Empty fields before authentication. |
| [Empty Class A](screens/11-live-empty.png) | No activity rows yet. |
| [Landscape overview](screens/12-live-overview.png) | One represented learner, three attempts, 30 confirmed points, 0.272 s. |
| [Expanded Sun while pending](screens/14-live-pending.png) | Literacy 78 ms, Numeracy 67 ms and Daily Living 127 ms. A queued repeat has no effect on the visible totals. The expanded view before queueing was identical. |
| [After automatic upload and Refresh](screens/15-live-synced.png) | Literacy increases to two attempts and 131 ms. The class has four attempts, 40 points and 325 ms. |
| [Database unavailable](screens/16-live-error.png) | HTTP 503 clears the report and offers Retry. |
| [Recovered Class A](screens/17-live-recovery.png) | After PostgreSQL restarts, Retry returns Sun at 40 despite a replay. Moon already has an attempt in Class B. |
| [Class B after switching](screens/18-live-class-b.png) | Only Moon appears with 10 points. Compare the previous frame and the two API responses in journey.txt. |
| [Automated output](screens/19-automated-results.png) | Browser screenshot of sanitized report stdout plus the full suite’s final line. |

The short durations come from automated taps. They are neither learner benchmarks nor application response times. The separate service run in host.txt used controlled durations. Keep those two datasets separate.
