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
 const pin=String(randomInt(1000,10000));
 const client=new (require('pg').Client)({connectionString});
 await client.connect();
 try {
   await client.query(fs.readFileSync(path.resolve(__dirname,'../../database/migrations/001_ppdk.sql'),'utf8'));
   await require('../src/seed')(client,{SUN_PIN:pin,MOON_PIN:String(randomInt(1000,10000)),
     TEACHER_PASSWORD:randomUUID(),SECOND_TEACHER_PASSWORD:randomUUID(),ADMIN_PASSWORD:randomUUID()});
 }finally{await client.end();}

 const db=new (require('pg').Pool)({connectionString,connectionTimeoutMillis:3000});
 const app=require('../src/index')(db,randomUUID());
 const proxy=require('express')();
 let once=true, first, retried, down=false, timer;
 function log(line){console.log(line);fs.appendFileSync(path.join(root,'..',path.basename(root)+'-tablet.txt'),line+'\n');}
 fs.writeFileSync(path.join(root,'..',path.basename(root)+'-tablet.txt'),new Date().toISOString()+'\n');
 proxy.get('/api/qa-once',(req,res)=>{if(!once)return res.sendStatus(404);once=false;res.send(pin)});
 proxy.use((req,res,next)=>{
   res.on('finish',()=>{
     if(req.url!='/api/progress')return;
     log('POST progress '+res.statusCode);
     if(res.statusCode===200&&!down){down=true;database(false);log('PostgreSQL stopped. Node still running.');}
     else if(res.statusCode===503){
       first=req.body.attemptId;
       if(!timer)timer=setTimeout(()=>{database(true); log('PostgreSQL restarted.');},3500);
     }else if(res.statusCode===200) retried=req.body.attemptId;
   });
   next();
 });
 proxy.use(app);
 const listener=proxy.listen(0,'127.0.0.1');
 await require('events').once(listener,'listening');
 try{
   const url='http://10.0.2.2:'+listener.address().port+'/api';
   const child=require('child_process').spawn('cmd.exe',['/d','/c','flutter test -d emulator-5574 integration_test/arif_test.dart --reporter expanded --dart-define=API_BASE='+url],{cwd:path.resolve(__dirname,'../../work/android-recovery'),stdio:['inherit','pipe','inherit']});
   child.stdout.on('data',buf=>{process.stdout.write(buf);for(const line of String(buf).split(/\r?\n/))if(line.includes('ANDROID SQLite'))fs.appendFileSync(path.join(root,'..',path.basename(root)+'-tablet.txt'),line+'\n')});
   const [code]=await require('events').once(child,'exit');
   assert.equal(code,0);assert.ok(first && first===retried);
   const {rows}=await db.query('SELECT count(*) AS n,sum(points) AS points FROM progress');
   assert.equal(Number(rows[0].n),2);assert.equal(Number(rows[0].points),20);
   log('PASS Android retry used same UUID. PostgreSQL 2 attempts, 20 points. No Node restart.');
 }finally{clearTimeout(timer);listener.close();await db.end();}
}
main().catch(e=>{console.error(e.message);process.exitCode=1}).finally(()=>{
 if(up)database(false);
 if(!fs.existsSync(path.join(data,'postmaster.pid')))fs.rmSync(root,{recursive:true,force:true});
});

