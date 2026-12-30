module.exports = db => ({
  async account(username) {
    return (await db.query('SELECT id,role,password_hash FROM users WHERE username=$1',[username])).rows[0];
  },
  async save(userId, result, points) {
    const {attemptId,activityId,correct,total,durationMs} = result;
    const client = await db.connect();
    try {
      await client.query('BEGIN ISOLATION LEVEL READ COMMITTED');
      // Serialize completions for one learner so each subsequent sum sees prior commits.
      const child = await client.query("SELECT id FROM users WHERE id=$1 AND role='child' FOR UPDATE",[userId]);
      if (!child.rowCount) throw Object.assign(new Error(), {http:403});
      const args = [attemptId,userId,activityId,correct,total,durationMs];
      const inserted = await client.query(
        'INSERT INTO progress(attempt_id,user_id,activity_id,correct,total,duration_ms,points) VALUES($1,$2,$3,$4,$5,$6,$7) ON CONFLICT(attempt_id) DO NOTHING',
        [...args,points]);
      if (!inserted.rowCount) {
        const match = await client.query(
          'SELECT points FROM progress WHERE attempt_id=$1 AND user_id=$2 AND activity_id=$3 AND correct=$4 AND total=$5 AND duration_ms=$6',args);
        if (!match.rowCount) throw Object.assign(new Error(), {http:409});
        points = match.rows[0].points;
      }
      const sum = await client.query('SELECT sum(points) AS score FROM progress WHERE user_id=$1',[userId]);
      await client.query('COMMIT');
      return {attemptId,points,totalPoints:Number(sum.rows[0].score)};
    } catch (error) {
      await client.query('ROLLBACK');
      throw error;
    } finally { client.release(); }
  },
  async reports(id) {
    const {rows} = await db.query(`
      SELECT u.id AS "userId", u.name, p.activity_id AS "activityId",
             count(*)::float8 AS attempts, sum(p.points)::float8 AS points,
             sum(p.duration_ms)::float8 AS "durationMs"
      FROM users t JOIN users u ON u.class_id=t.class_id
      JOIN progress p ON p.user_id=u.id
      WHERE t.id=$1 AND t.role='teacher' AND u.role='child'
      GROUP BY u.id,p.activity_id ORDER BY u.id,p.activity_id`,[id]);
    return {rows};
  }
});
