const test = require('node:test');
const assert = require('node:assert/strict');
const {randomUUID} = require('node:crypto');

// Test-only transport for a disposable, empty PostgreSQL database without npm.
// Only internally generated fixtures are allowed through this adapter.
function openSession() {
  const session = require('node:child_process').spawn('psql',['-X','-qAt','-v','ON_ERROR_STOP=1'],
    {stdio:['pipe','pipe','inherit']});
  const lines = require('node:readline').createInterface({input:session.stdout})[Symbol.asyncIterator]();
  const db = {
    connect:async ()=>db, release(){}, close:()=>session.stdin.end(),
    async query(sql,args=[]) {
      sql = sql.trim().replace(/\$(\d+)/g,(_,i)=>{
        const value = String(args[i-1]);
        assert.match(value,/^[a-zA-Z0-9-]+$/);
        return "'"+value+"'";
      });
      if (/^SELECT/i.test(sql)) sql = 'SELECT row_to_json(r) FROM ('+sql+') r';
      session.stdin.write(sql.replace(/;$/,'')+';\n\\echo END :ROW_COUNT\n');
      const rows = [];
      while (true) {
        const {done,value} = await lines.next();
        assert.ok(!done,'psql exited early');
        if (value.startsWith('END ')) return {rows,rowCount:Number(value.slice(4))};
        rows.push(JSON.parse(value));
      }
    }
  };
  return db;
}
test('real PostgreSQL via psql: replay, rollback, class scope and totals',
  {skip:process.env.PPDK_PSQL_TEST!=='1' && 'requires disposable PGDATABASE and psql'},async ()=>{
  const db = openSession();
  try {
    const migration = require('node:fs').readFileSync(require('node:path').resolve(__dirname,
      '../../database/migrations/001_ppdk.sql'),'utf8');
    const schema = 'qa_'+randomUUID().replaceAll('-','');
    await db.query('CREATE SCHEMA '+schema);
    await db.query('SET search_path TO '+schema);
    try {
      await db.query(migration);
      await db.query(migration);
      await db.query(`INSERT INTO classes VALUES ('A'),('B');
        INSERT INTO users VALUES ('a','a','Sun','fixture','child','A'),
        ('b','b','Moon','fixture','child','B'),('t','t','Teacher','fixture','teacher','A')`);
      const repo = require('../src/repositories/pg')(db);
      assert.equal((await repo.account('a')).role,'child');
      const data = {attemptId:randomUUID(),activityId:'living',correct:4,total:4,durationMs:350};
      for (let i=0;i<2;i++) assert.deepEqual(await repo.save('a',data,10),
        {attemptId:data.attemptId,points:10,totalPoints:10});
      await assert.rejects(repo.save('a',{...data,durationMs:9},10),{http:409});
      await assert.rejects(repo.save('b',data,10),{http:409});
      await repo.save('b',{...data,attemptId:randomUUID()},10);
      const report = await repo.reports('t');
      assert.deepEqual(report.rows,[{userId:'a',name:'Sun',activityId:'living',attempts:1,points:10,durationMs:350}]);
      console.log('Verified teacher A after replay and class B insert:',JSON.stringify(report));
      assert.equal((await repo.save('a',{...data,attemptId:randomUUID()},10)).totalPoints,20);
      const other = openSession();
      try {
        await other.query('SET search_path TO '+schema);
        const second = require('../src/repositories/pg')(other);
        const concurrent = {...data,attemptId:randomUUID()};
        const results = await Promise.all([repo,second].map(r=>r.save('a',concurrent,10)));
        assert.deepEqual(results.map(r=>r.totalPoints),[30,30]);
        const distinct = await Promise.all([repo,second].map(r=>
          r.save('a',{...data,attemptId:randomUUID()},10)));
        assert.deepEqual(distinct.map(r=>r.totalPoints).sort((a,b)=>a-b),[40,50]);
        const final = await repo.reports('t');
        assert.equal(final.rows[0].attempts,5);
        assert.equal(final.rows[0].points,50);
        console.log('Two PostgreSQL sessions: duplicate totals 30/30, distinct totals 40/50, 5 rows for class A');
      } finally { other.close(); }
    } finally { await db.query('DROP SCHEMA '+schema+' CASCADE'); }
  } finally { db.close(); }
});
