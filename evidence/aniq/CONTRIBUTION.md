# Submission support • Aniq

## Contribution paragraph for the group summary

I implemented the teacher dashboard and progress reports in client/lib/features/teacher/reports.dart and report_data.dart. Teachers can refresh confirmed progress, expand a learner’s three activity totals and copy class totals without names. I added client/test/reports_test.dart and documented the checks in evidence/aniq/. All 22 report tests passed alongside 33 existing Flutter tests. On the Windows host I verified that Sun’s queued repeat stayed out of the report until automatic upload, then added 10 points once. I also checked teacher class isolation and recovery from a database outage. I built the debug APK in a disposable checkout and verified the same flow on an Android 17 tablet emulator, including airplane mode, class switching, database recovery and enlarged portrait text. Both Android integration tests passed.

## Architecture and quality evidence

- **Usability and accessibility, D1/D8.** Compare the landscape dashboard with the portrait 2× text test. Learner activities remain separate from teacher details.
- **Reliability, D2.** Show the pending, refreshed and recovered screens. The dashboard reads confirmed server data while the existing queue handles retry.
- **Maintainability, D3.** Trace the page, report service and independently tested aggregation code. The existing API and data model remain unchanged.
- **Privacy and security, D6.** Compare Class A and B views. The host checks also exercised child and admin denial on the teacher endpoint.
- **Integrity, D7.** Reconcile database totals and the unchanged score after duplicate replay.

## Suggested 20–30 second narration

“As a teacher, I can expand Sun’s report to see attempts, confirmed points and learning time for each activity. While a repeat lesson was offline, the report stayed at 30 points. After automatic sync, Refresh showed 40. Replaying the attempt added nothing. When I switched to the other teacher, only Moon appeared because the server checks both role and class.”

## Five-member evidence checklist

These are review assignments. Confirm each member’s final contribution and identifying details with the team before submission.

- [ ] Ilham — confirm sign-in, role routing, accessibility controls and the final teacher import on the tablet.
- [ ] Arif — attach sanitized API denial, database isolation and duplicate-attempt results.
- [ ] Ammar — show the three activities, replay and mute. Confirm audio separately on the recording.
- [ ] Aiman — show pending progress, persistence across restart and automatic upload on Android.
- [ ] Aniq — include the before/after dashboard, teacher switch, test output and stated host limitations.

For the 1–2 page group document, confirm the official group details, member contributions, repository access and working demonstration link. Check playback and viewer access. Keep secrets out of the document, repository and recording. The rubric allocates 40 marks to functionality, 40 to quality evidence and 20 to presentation. Show the use case first, then the observed change and its architectural explanation.
