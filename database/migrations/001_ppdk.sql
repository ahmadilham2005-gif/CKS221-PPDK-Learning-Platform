BEGIN;
CREATE TABLE IF NOT EXISTS classes (id text PRIMARY KEY);
CREATE TABLE IF NOT EXISTS users (
 id text PRIMARY KEY, username text UNIQUE NOT NULL, name text NOT NULL,
 password_hash text NOT NULL, role text NOT NULL CHECK(role IN ('child','teacher','admin')),
 class_id text REFERENCES classes(id), CHECK(role='admin' OR class_id IS NOT NULL)
);
CREATE TABLE IF NOT EXISTS activities (
 id text PRIMARY KEY, rounds integer NOT NULL CHECK(rounds>0), UNIQUE(id,rounds)
);
INSERT INTO activities VALUES ('literacy',2),('numeracy',2),('living',4) ON CONFLICT DO NOTHING;
CREATE TABLE IF NOT EXISTS progress (
 attempt_id uuid PRIMARY KEY, user_id text NOT NULL REFERENCES users(id),
 activity_id text NOT NULL, correct integer NOT NULL, total integer NOT NULL,
 duration_ms integer NOT NULL CHECK(duration_ms>=0), points integer NOT NULL,
 FOREIGN KEY(activity_id,total) REFERENCES activities(id,rounds),
 CHECK(correct BETWEEN 0 AND total),
 CHECK(points=CASE WHEN correct=total THEN 10 ELSE 0 END)
);
CREATE INDEX IF NOT EXISTS progress_child ON progress(user_id,activity_id);
COMMIT;
