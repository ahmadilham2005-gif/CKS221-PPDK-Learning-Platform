const bcrypt = require('bcryptjs');
async function seed(db,env) {
  const accounts = [
    ['child1','Sun','child','A',env.SUN_PIN],
    ['child2','Moon','child','B',env.MOON_PIN],
    ['teacher1','Demo Teacher','teacher','A',env.TEACHER_PASSWORD],
    ['teacher2','Second Teacher','teacher','B',env.SECOND_TEACHER_PASSWORD],
    ['admin1','Demo Admin','admin',null,env.ADMIN_PASSWORD]
  ];
  for (const [id,,role,,password] of accounts) {
    if (!password || Buffer.byteLength(password)>72 ||
        !(role==='child' ? /^\d{4,8}$/.test(password) : password.length>=12))
      throw Error('Missing or invalid demo credential for '+id);
  }
  await db.query('BEGIN');
  try {
    await db.query("INSERT INTO classes VALUES ('A'),('B') ON CONFLICT DO NOTHING");
    for (const [id,name,role,group,password] of accounts) {
      await db.query(`INSERT INTO users(id,username,name,role,class_id,password_hash)
        VALUES($1,$1,$2,$3,$4,$5) ON CONFLICT(id) DO UPDATE
        SET password_hash=excluded.password_hash, name=excluded.name,
            role=excluded.role,class_id=excluded.class_id,username=excluded.username`,
        [id,name,role,group,await bcrypt.hash(password,12)]);
    }
    await db.query('COMMIT');
  } catch (error) { await db.query('ROLLBACK'); throw error; }
}
module.exports = seed;
if (require.main===module) {
  if (!process.env.DATABASE_URL) throw Error('Set DATABASE_URL');
  const db = new (require('pg').Client)({connectionString:process.env.DATABASE_URL});
  db.connect().then(()=>seed(db,process.env)).catch(()=>{
    console.error('Seed failed. Check migration, connection and demo credentials.');
    process.exitCode=1;
  }).finally(()=>db.end());
}
