const {spawnSync,fork}=require('node:child_process');
const fs=require('node:fs'), path=require('node:path'),os=require('node:os');
const {randomUUID,randomInt}=require('node:crypto');
const assert=require('node:assert/strict');
const {setTimeout:wait}=require('node:timers/promises');
const root=fs.mkdtempSync(path.join(os.tmpdir(),'ppdk-restart-'));
const data=path.join(root,'cluster');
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
 const pin=String(randomInt(1000,10000));
 const client=new (require('pg').Client)({connectionString});
 await client.connect();
 try {
   await client.query(fs.readFileSync(path.resolve(__dirname,'../../database/migrations/001_ppdk.sql'),'utf8'));
   await require('../src/seed')(client,{SUN_PIN:pin,MOON_PIN:String(randomInt(1000,10000)),
     TEACHER_PASSWORD:randomUUID(),SECOND_TEACHER_PASSWORD:randomUUID(),ADMIN_PASSWORD:randomUUID()});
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
 const login={username:'child1',password:pin};
 const {token}=await post('login',login,200);
 const attempt={attemptId:randomUUID(),activityId:'living',total:4,correct:4,durationMs:2000};
 const save=(body,status)=>post('progress',body,status,token);
 assert.equal((await save(attempt,200)).totalPoints,10);
 database(false);
 await wait(500);
 console.log('PostgreSQL stopped. API exit code:',api.exitCode);
 assert.equal(api.exitCode,null);
 await save(attempt,503);
 await post('login',login,503);
 database(true);
 assert.equal((await save(attempt,200)).totalPoints,10);
 assert.equal((await save({...attempt,attemptId:randomUUID()},200)).totalPoints,20);
 await post('login',login,200);
 console.log('PASS same Node process and original JWT. Replay 10, new completion 20.');
}
main().catch(e=>{console.error(e.message);process.exitCode=1;}).finally(()=>{
 if(api && api.exitCode===null) api.kill();
 if(up) database(false);
 if(!fs.existsSync(path.join(data,'postmaster.pid'))) fs.rmSync(root,{recursive:true,force:true});
});

