# Group 9 | Arif | PostgreSQL restart patch

Apply to a fresh copy of the integration tree. Compare server/src/index.js
and server/src/routes/api.js before merging if Ilham changed either file.
The runtime changes are the idle pool error handler and the 503 mapping.
Keep the Flutter code, existing single SQLite queue, seed and schema intact.
No new dependencies. No change to success responses, scoring or JWT format.

v4 added the local persistent demo, Windows launcher, verification files
and updated notes relative to v3. Tablet v2 already carries the demo plus
tablet targeting. Do not replace the tablet launcher with the older v4 one.
The PostgreSQL restart fix is a separate patch.

Start Node once with the patch. A database restart can close idle sockets.
pg discards those clients and the pool error handler keeps Node running.
During an outage keep pending data and retry the same attemptId on 503
with bounded backoff. The next request acquires a fresh connection.
GET /api/health remains a process check. Verify recovery with a real login
or an authenticated write. Restarting the Node process itself or allowing
a JWT to expire is a separate scenario.

Test environment: Node 26.15.1, PostgreSQL 18.6, pg 8.23.1, express 5.3.0,
bcryptjs 3.0.3, jsonwebtoken 9.0.3. Run from server with PostgreSQL bin on PATH.
Use node qa/restart.js for a disposable local cluster and synthetic users.
It does not target the demo database. Run node --test --test-reporter=spec
with TEST_DATABASE_URL and PPDK_PSQL_TEST=1 configured per ARIF.md.

Before the patch, shutting down PostgreSQL after login and one completion
raised an unhandled error event and Node exited with code 1. The patched
run retained the same server process and JWT. See the accompanying logs.
A database outage during an in-flight commit may still require a replay.
No Android client retest was performed for this patch.
