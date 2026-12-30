const test = require('node:test');
const assert = require('node:assert/strict');
const {randomUUID,randomInt} = require('node:crypto');

test('live Express + pg: login, roles, class scope, concurrent retry and conflict',
  {skip:!process.env.TEST_DATABASE_URL && 'set TEST_DATABASE_URL for a disposable database'},async ()=>{
  const {Pool} = require('pg');
  const schema = 'qa_'+randomUUID().replaceAll('-','');
  const db = new Pool({connectionString:process.env.TEST_DATABASE_URL,options:'-c search_path='+schema});
  let server;
  try {
    const client = await db.connect();
    try {
      await client.query('CREATE SCHEMA '+schema);
      await client.query(require('node:fs').readFileSync(require('node:path').resolve(__dirname,
        '../../database/migrations/001_ppdk.sql'),'utf8'));
      const env = {SUN_PIN:String(randomInt(1000,10000)),MOON_PIN:String(randomInt(1000,10000)),
        TEACHER_PASSWORD:randomUUID(),SECOND_TEACHER_PASSWORD:randomUUID(),ADMIN_PASSWORD:randomUUID()};
      const seed = require('../src/seed');
      await seed(client,env);
      await seed(client,env);
      const seeded = await client.query('SELECT password_hash FROM users WHERE username=$1',['child1']);
      assert.equal(await require('bcryptjs').compare(env.SUN_PIN,seeded.rows[0].password_hash),true);
      const key = randomUUID();
      server = require('../src/index')(db,key).listen(0,'127.0.0.1');
      await require('node:events').once(server,'listening');
      async function call(path,status,token,body) {
        const response = await fetch('http://127.0.0.1:'+server.address().port+'/api/'+path,{
          method:body?'POST':'GET',headers:{'Content-Type':'application/json',
            ...(token?{Authorization:'Bearer '+token}:{})},body:JSON.stringify(body)});
        assert.equal(response.status,status,path);
        console.log(body?'POST':'GET','/api/'+path,response.status);
        return response.json();
      }
      const login = async (username,password)=>(await call('login',200,null,{username,password})).token;
      await call('login',401,null,{username:'child1',password:randomUUID()});
      const child = await login('child1',env.SUN_PIN);
      const other = await login('child2',env.MOON_PIN);
      const teacher = await login('teacher1',env.TEACHER_PASSWORD);
      const jwt = require('jsonwebtoken');
      const claims = jwt.verify(child,key,{algorithms:['HS256']});
      assert.equal(claims.sub,'child1');
      assert.equal(claims.exp-claims.iat,1800);
      const expired = jwt.sign({role:'teacher'},key,{subject:'teacher1',expiresIn:-1});
      await call('teacher/reports',401,expired);
      await call('teacher/reports',401,jwt.sign({role:'teacher'},randomUUID(),{subject:'teacher1',expiresIn:60}));
      await call('admin',200,await login('admin1',env.ADMIN_PASSWORD));
      for (const path of ['teacher/reports','admin']) {
        await call(path,401);
        await call(path,401,'invalid');
        await call(path,403,child);
      }
      const data = {attemptId:randomUUID(),activityId:'literacy',correct:2,total:2,durationMs:230};
      await call('progress',403,teacher,data);
      const results = await Promise.all([1,2].map(()=>call('progress',200,child,data)));
      for (const result of results) assert.deepEqual(result,{attemptId:data.attemptId,points:10,totalPoints:10});
      await call('progress',409,child,{...data,durationMs:10});
      await call('progress',409,other,data);
      await call('progress',200,other,{...data,attemptId:randomUUID()});
      const saved = await db.query('SELECT points FROM progress WHERE attempt_id=$1',[data.attemptId]);
      assert.equal(saved.rowCount,1);
      assert.equal(saved.rows[0].points,10);
      console.log('Concurrent replay | PostgreSQL rows:',saved.rowCount,'| points:',saved.rows[0].points);
      assert.deepEqual(await call('teacher/reports',200,teacher),{rows:[
        {userId:'child1',name:'Sun',activityId:'literacy',attempts:1,points:10,durationMs:230}]});
    } finally { client.release(true); }
  } finally {
    server?.close();
    try { await db.query('DROP SCHEMA IF EXISTS '+schema+' CASCADE'); }
    finally { await db.end(); }
  }
});
