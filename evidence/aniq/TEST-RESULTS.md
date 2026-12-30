# Teacher reports verification • 30 December 2026

Windows host, source base 50ce352 and the teacher files in this change. All accounts and progress are synthetic. See [integration notes](INTEGRATION.md) for versions and reproduction steps.

## Build and regression

| Command in disposable client | Observed outcome | Evidence |
|---|---|---|
| flutter pub get | Pass. Locked dependencies resolved. Four newer incompatible versions were reported. | build.txt |
| flutter analyze | 15 info notices, 0 warnings, 0 errors. Default analyzer treats infos as fatal. 14 Material import deprecations and one unnecessary interpolation brace. | [analysis.txt](analysis.txt) |
| flutter test test/reports_test.dart | Pass, 22/22 | [reports.txt](reports.txt) |
| flutter test | Pass, 55/55 including all 33 existing tests and the same 22 report tests | [full.txt](full.txt) |
| flutter build apk --debug | Pass on rerun with integrated import. Earlier SDK blocker resolved. | [build.txt](build.txt) |

The initial host suite used the original main import. A [second full run](android/suite.txt) with the new import passed all 55 tests. The two separate live runs below used disposable test drivers and are excluded from 55. Output paths were stripped and a synthetic authentication fixture was redacted. [Screenshot of the saved test output](screens/19-automated-results.png).

## Automated cases • fixtures and mock HTTP

Each row links to its named case in reports.txt. The aggregation fixture has three rows for one ID and a fourth for another ID with the same display name. Numeric values are already aggregated. T09 is the case named “handles 200” with an invalid body.

| ID and objective | Precondition | Steps | Expected | Actual | Status | Evidence | Decision |
|---|---|---|---|---|---|---|---|
| T01 Teacher GET | Valid row | Load and inspect request | Authenticated GET to report path | Correct method, URL, auth and Sun | Pass | reports.txt | D6 |
| T02 Aggregate | Fixture | Read first learner | 6 attempts, 60 points, 27124 ms | 6, 60, 27124 | Pass | reports.txt | D7 |
| T03 Points | Fixture | Sum class points | 90 | 90 | Pass | reports.txt | D7 |
| T04 Attempts | Fixture | Sum counts | 9 | 9 | Pass | reports.txt | D7 |
| T05 Duration | Fixture | Sum milliseconds | 42124 | 42124 | Pass | reports.txt | D7 |
| T06 Activities | Fixture | Read each breakdown | Literacy 30, Numeracy 20, Living 10 | 30, 20, 10 | Pass | reports.txt | D3 |
| T07 Identity | Same name, two IDs | Inspect learner totals | Separate learners | 60 and 30 | Pass | reports.txt | D7 |
| T08 Empty | Empty rows | Open report | Empty message, no totals | Message only | Pass | reports.txt | D1 |
| T09 Invalid JSON | Truncated 200 body | Load | Reject invalid data | Invalid report error | Pass | reports.txt | D3 |
| T10 Timeout | Hung request | Advance clock 9 s | Loading replaced by timeout | Timeout shown | Pass | reports.txt | D2 |
| T11 Expiry | 401 | Load | Expired error | Expired | Pass | reports.txt | D6 |
| T12 Forbidden | 403 | Load | Access denied | Forbidden | Pass | reports.txt | D6 |
| T13 Unavailable | 503 | Load | Service unavailable | Unavailable | Pass | reports.txt | D2 |
| T14 Refresh | Sun then empty | Tap Refresh | Replace old data | Sun removed | Pass | reports.txt | D2 |
| T15 Recovery | 503 then success | Tap Retry | Learner restored | Sun visible, retry cleared | Pass | reports.txt | D2 |
| T16 Stale reply | Delayed first session | Switch, finish old GET | Current user only | Moon retained | Pass | reports.txt | D6 |
| T17 Landscape | 1280 × 800, DPR 1 | Retry, refresh, expand, expire | Three labels then clear | All labels, no Sun after 401 | Pass | reports.txt | D1, D8 |
| T18 Portrait | 360 × 740 at 2× | Scroll, expand, advance expiry | Readable details then lock | No layout exception, expired | Pass | reports.txt | D1, D6 |
| T19 Logout | Two sessions | Unmount then reopen | No old child | Only Moon | Pass | reports.txt | D8 |
| T20 Sync visibility | Repeated server snapshots | Refresh three times | 30, 40, 40 | 4 attempts, 40 points, 17 s | Pass | reports.txt | D2, D7 |
| X01 Export and precision | Two IDs | Format time and CSV | Exact milliseconds and aggregate fields | 1 h 0 min 15.001 s, CSV 2/9/90/3630001 | Pass | reports.txt | D7 |
| X02 Invalid rows | Mixed records | Parse seven bad variants | Reject whole payload | All rejected | Pass | reports.txt | D3, D7 |

## Live host checks

H uses supplied completion durations. J uses durations captured from automated Flutter widget taps on a second clean database. Those durations measure test interactions only. Both runs used real authenticated loopback requests, Express, PostgreSQL, SQLite FFI and ProgressSync. A test transport interrupted the learner POST only. No network settings were changed. No manual flush was used to recover the pending attempt.

| ID and objective | Preconditions | Steps | Expected | Actual | Status | Evidence | Decision |
|---|---|---|---|---|---|---|---|
| H1 Access | Seeded roles | Read as child, admin and anonymous | 403, 403, 401 | All three matched | Pass | host.txt | D6 |
| H2 Reconcile | Empty class A | Record three completions, compare API to service | 3, 30, 37000 ms | Matched all rows | Pass | host.txt | D3, D7 |
| H3 Class scope | Both classes populated | Read as each teacher | Only own class | A Sun, B Moon | Pass | host.txt | D6 |
| H4 Retry and replay | A at 30 | Block POST, record, restore, replay UUID | One pending then one credit | Pending 1 to 0, 30 to 40, replay 40 | Pass | host.txt | D2, D7 |
| H5 Outage | Active API | Stop PostgreSQL, read, restart, read | 503 then 40 | Matched | Pass | host.txt | D2 |
| J1 Lesson flow | Fresh authenticated sessions | Tap A/B, 2/3 and handwashing sequence, submit through sync, refresh | 0 to 30 | 3 attempts, 30 points, 272 ms | Pass | journey.txt, 12-live-overview.png | D3, D7 |
| J2 Pending | Teacher connected | Block fourth completion upload, refresh | Confirmed totals unchanged | 30 and 272 ms | Pass | 14-live-pending.png | D2 |
| J3 Automatic upload | One queued entry | Restore transport, wait, refresh | Exactly +10 | 4 attempts, 40 points, 325 ms | Pass | 15-live-synced.png | D2, D7 |
| J4 Recovery | Replay sent | Stop DB, refresh, restart, Retry | No stale totals then 40 | 503 then 200 with 40 | Pass | journey.txt, 16-live-error.png, 17-live-recovery.png | D2, D7 |
| J5 Switch | A and B populated | Sign out A, open B | Dashboard clears, only Moon returns | Sun absent, Moon 10 | Pass | journey.txt, 18-live-class-b.png | D6, D8 |
| J6 SQL totals | Completed journey | Group progress by learner in PostgreSQL | Match report | Sun 4/40/325 ms, Moon 1/10/7000 ms | Pass | sql.txt | D7 |

[Host service log](host.txt) · [Widget journey log](journey.txt) · [Screenshot captions](README.md)

## Android acceptance • installed debug APK

[Device, build, test logs and 16 screenshots](android/README.md) from a separate Android 17 emulator run. The role checks used a fresh local PostgreSQL database. Timestamps and durations differ from the host fixtures.

| ID and objective | Preconditions | Steps | Expected | Actual | Status | Evidence | Decision |
|---|---|---|---|---|---|---|---|
| A1 Tablet and role flow | Empty Class A, seeded B | Use real login, play all three, sign out, refresh as teacher1, then switch to teacher2 | +30 and own class only | Sun 3/30/35965 ms, Moon 1/10/7000 ms, separate views | Pass | [Sun](android/08-breakdown.png), [Moon](android/10-moon.png) | D1, D6, D8 |
| A2 Device resilience | Connected host teacher session, tablet signed in as Sun | Disconnect tablet, complete Literacy, read API, reconnect, refresh twice | No premature credit, then +10 once | Pending 1 and 30 points, then 4 attempts, 40 points, 43633 ms | Pass | [Pending](android/11-offline.png), [Refresh](android/13-after.png), [SQL](android/api-sql.txt) | D2, D7 |
| A3 Recovery | Active teacher and API | Stop PostgreSQL, refresh, restart, retry | Clear old report and recover | 503 with Retry, then 200 with 40 points | Pass | [Outage](android/14-outage.png), [Recovery](android/15-recovered.png) | D2, D7 |
| A4 Accessible portrait | Populated report | Rotate and enable all display preferences, expand | Readable totals and activities | Two columns, all activities visible | Pass | [Portrait](android/16-portrait.png) | D1, D8 |
| A5 Learner integration | Android integration runner | Run repository tablet journey with injected authentication | Counting reward and logout | Passed at 1280 × 800 | Pass | [Log](android/integration.txt) | D1, D8 |
| A6 Clip completion | Bundled audio and test APK | Play each clip to completion | Nine completion events | All nine reported | Pass | [Log](android/integration.txt) | D5 |

The integration runner’s two tests are separate from the 55 host tests. No release APK, physical hardware, clipboard round-trip, audible playback quality or latency measurement was assessed.
