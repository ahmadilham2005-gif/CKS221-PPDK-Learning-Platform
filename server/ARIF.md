# Group 9 • local API handoff

Overlay this ZIP at the starter root. Keep its original server/package.json,
src/services/reward.js and test/reward.test.js. No dependency changes.
Starter ranges are express ^5.1.0, pg ^8.16.0, jsonwebtoken ^9.0.2 and bcryptjs ^3.0.2.
Use Node 22+ and PostgreSQL 18. Run from server with npm and psql on PATH.

## Local setup

For automated verification on Windows with Node, npm and PostgreSQL 18,
run from the starter root in PowerShell:

    .\server\verify.ps1

This installs dependencies in server, creates a temporary loopback-only
PostgreSQL cluster with a random password, runs both test suites and shuts
the cluster down. No manual demo credentials are needed for this check.
Use -SqlOnly to skip npm and the HTTP suite. The full run should report
8 passed with zero skipped. A skipped HTTP test is incomplete evidence.
Use the following separate setup for the persistent classroom demo.

Use an empty synthetic demo database. Configure PGHOST, PGPORT, PGUSER and
PGDATABASE for psql and point DATABASE_URL at that same database for Node.
Use a private environment for credentials. Never put them in Git, screenshots
or command history. Set JWT_SECRET to a randomly generated signing key
(at least 32 random bytes encoded as hex). Set all five seed variables.
PINs are strings of 4–8 digits. Staff passwords need at least 12 characters.
All bcrypt inputs are limited to 72 UTF-8 bytes.

| Username | Class | Environment variable |
|---|---|---|
| child1 (Sun) | A | SUN_PIN |
| child2 (Moon) | B | MOON_PIN |
| teacher1 | A | TEACHER_PASSWORD |
| teacher2 | B | SECOND_TEACHER_PASSWORD |
| admin1 | all (admin endpoint only) | ADMIN_PASSWORD |

    npm install
    psql -v ON_ERROR_STOP=1 -f ../database/migrations/001_ppdk.sql
    node src/seed.js
    npm start

Reseeding updates demo identities and hashes without erasing attempts.
Use http://127.0.0.1:3000/api on the host and http://10.0.2.2:3000/api
on the Android emulator. HTTP is for local development only. Use HTTPS for
remote access. No browser CORS or Flutter changes are included.

## Review and verification

POST /api/login with JSON username and password returns token, userId and role.
Use Authorization Bearer with that token for the other routes. HS256 tokens
expire after 30 minutes. Routes enforce exact roles before controller dispatch.
The service derives identity from the verified subject, validates duration and UUID,
and delegates scoring to the existing reward function. Partial scores earn zero.
POST /api/progress serializes writes per child by locking that user's row.
A unique UUID prevents double credit. Identical retries return the current sum.
A changed payload or different owner gets 409. GET /api/teacher/reports joins
the teacher's current class to children with attempts. GET /api/admin returns
admin identity only. Health is a process check, not a database check.

For the live HTTP test set TEST_DATABASE_URL to a separate disposable PostgreSQL
database with CREATE SCHEMA permission. Run node --test after npm install.
The test creates a random schema, seeds twice, exercises real roles and concurrent
requests on an ephemeral loopback port, then drops only that schema.
For the independent SQL test, point the PG variables at a disposable database
and set PPDK_PSQL_TEST=1 before node --test. This test uses a test-only psql
adapter and synthetic rows. Test switches are independent.

Observed on Node 26.15.1, npm 11.21.3 and PostgreSQL 18.6 with both test
switches enabled on a disposable cluster. From server, node --test --test-reporter=spec
passed 8 tests with zero failures or skips. See test-results.txt.
Installed versions were express 5.3.0, pg 8.23.1, bcryptjs 3.0.3 and jsonwebtoken 9.0.3.
Unit tests use doubles. The separate live HTTP suite uses real signing,
bcrypt, Express and pg on an ephemeral loopback port. It checks both 403s,
teacher scope, duplicate credit and conflicting replays. Android sync and
the complete verify.ps1 workflow were not exercised in this run.
Before remote deployment add login throttling, token revocation policy and TLS.
The feature/arif-api starter commit 7e3955b5 lists no database migration.
Two real psql sessions returned 30/30 for one concurrent retry and 40/50
for distinct submissions. This covers repository concurrency independently
of the HTTP driver. Use an empty demo DB.
