const {spawnSync,fork}=require('node:child_process');
const fs=require('node:fs'), path=require('node:path'),os=require('node:os');
const {randomUUID,randomInt}=require('node:crypto');
const assert=require('node:assert/strict');
const {setTimeout:wait}=require('node:timers/promises');
const root=fs.mkdtempSync(path.join(os.tmpdir(),'ppdk-restart-'));
const data=path.join(root,'cluster');
console.log('Output prefix:', root);
const port=randomInt(50000,59000);
const password=randomUUID();
const connectionString='postgresql://ppdk:'+password+'@127.0.0.1:'+port+'/postgres';
let up=false, api;
function run(tool,args){
 const proc=spawnSync(tool,args,{encoding:'utf8',stdio:'ignore',windowsHide:true,timeout:300000});
 if(proc.status!==0) throw Error(tool+' failed. Check PATH and the disposable test cluster.');
}
function database(start){
 const args=start?['-l',path.join(root,'pg.log'),'-o','-h 127.0.0.1 -p '+port,'start']:['-m','fast','stop'];
 run('pg_ctl',['-D',data,'-w',...args]);
 up=start;
}
async function main(){
 const file=path.join(root,'init.tmp');
 fs.writeFileSync(file,password+'\n',{mode:0o600});
 try{run('initdb',['-D',data,'-U','ppdk','-A','scram-sha-256','--pwfile='+file,'--locale=C','-E','UTF8','--no-sync']);}
 finally{fs.unlinkSync(file);}
 database(true);
 const staff=randomUUID(),moon=String(randomInt(1000,10000)); const pin=String(randomInt(1000,10000));
 const client=new (require('pg').Client)({connectionString});
 await client.connect();
 try {
   await client.query(fs.readFileSync(path.resolve(__dirname,'../../database/migrations/001_ppdk.sql'),'utf8'));
   await require('../src/seed')(client,{SUN_PIN:pin,MOON_PIN:moon,
     TEACHER_PASSWORD:staff,SECOND_TEACHER_PASSWORD:randomUUID(),ADMIN_PASSWORD:randomUUID()});
 }finally{await client.end();}
 const apiPort=randomInt(40000,48000);
 const base='http://127.0.0.1:'+apiPort+'/api/';
 api=fork(path.resolve(__dirname,'../src/index.js'),[],{env:{...process.env,PORT:String(apiPort),
   DATABASE_URL:connectionString,JWT_SECRET:randomUUID()},stdio:['ignore','ignore','pipe','ipc']});
 api.stderr.on('data',buf=>{if(String(buf).includes("Unhandled 'error' event")) console.log('Unhandled error event in API');});
 for(let i=0;i<100;i++){
   if(api.exitCode!==null) throw Error('API startup failed');
   if(await fetch(base+'health').then(r=>r.ok).catch(()=>false)) break;
   await wait(100);
 }
 async function post(route,body,status,token){
   const r=await fetch(base+route,{method:'POST',headers:{'Content-Type':'application/json',
     ...(token?{Authorization:'Bearer '+token}:{})},body:JSON.stringify(body),signal:AbortSignal.timeout(8000)});
   console.log(route,r.status);
   assert.equal(r.status,status);
   return r.json();
 }

 const {token}=await post('login',{username:'child1',password:pin},200);
 const teacher=(await post('login',{username:'teacher1',password:staff},200)).token;
 const second=(await post('login',{username:'child2',password:moon},200)).token;
 const db=new (require('pg').Client)({connectionString});
 await db.connect();
 const attempt={attemptId:randomUUID(),activityId:'literacy',correct:2,total:2,durationMs:1500};
 const start=Date.now();
 const at=async seconds=>wait(Math.max(0,start+seconds*1000-Date.now()));
 fs.writeFileSync(path.join(os.tmpdir(),path.basename(root)+'-live.jsonl'),'');
 function record(data){const row={t:(Date.now()-start)/1000,...data};fs.appendFileSync(path.join(os.tmpdir(),path.basename(root)+'-live.jsonl'),JSON.stringify(row)+'\n');console.log(row)}
 async function read(route,auth,status){
   const res=await fetch(base+route,{headers:{Authorization:'Bearer '+auth}});
   assert.equal(res.status,status);
   return {route,status:res.status,body:await res.json()};
 }
 try{
 record({route:'login',status:200,role:'child',user:'child1'});
 await at(4);record(await read('teacher/reports',token,403));
 await at(9);record(await read('admin',token,403));
 for(const time of [14,20]){
   await at(time);
   const response=await post('progress',attempt,200,token);
   const row=(await db.query('select count(*)::int as attempts,sum(points)::int as points from progress where attempt_id=$1',[attempt.attemptId])).rows[0];
   assert.equal(row.attempts,1);assert.equal(row.points,10);
   record({route:'progress',status:200,id:response.attemptId.slice(0,8),total:response.totalPoints,...row});
 }
 await at(26);
 await post('progress',{...attempt,attemptId:randomUUID()},200,second);
 const classes=(await db.query("select class_id,count(*)::int as n from users join progress on users.id=progress.user_id group by class_id order by class_id")).rows;
 assert.equal(classes.length,2);record({classes});
 await at(31);
 const report=await read('teacher/reports',teacher,200);
 assert.equal(report.body.rows.length,1);assert.equal(report.body.rows[0].userId,'child1');
 record(report);await at(40);record({end:true});
 }finally{await db.end()}
}
main().catch(e=>{console.error(e.message);process.exitCode=1;}).finally(()=>{
 if(api && api.exitCode===null) api.kill();
 if(up) database(false);
 if(!fs.existsSync(path.join(data,'postmaster.pid'))) fs.rmSync(root,{recursive:true,force:true});
});


