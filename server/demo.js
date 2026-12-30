// Windows local demo only. Run with node demo.js from server.
const {spawnSync} = require('node:child_process');
const path = require('node:path');
const fs = require('node:fs');
const crypto = require('node:crypto');
const {Pool} = require('pg');
const makeApp = require('./src/index');
const seed = require('./src/seed');
const dir = path.join(process.env.LOCALAPPDATA,'PPDK-Group9-Demo');
const data = path.join(dir,'postgres18');
const bin = process.env.PPDK_PG_BIN || 'C:/Program Files/PostgreSQL/18/bin';
function pg(tool,args,input) {
  const r = spawnSync(path.join(bin,tool+'.exe'),args,{input,stdio:['pipe','inherit','inherit'],windowsHide:true});
  if (r.status !== 0) throw Error(tool+' failed');
}
function readPrivate(prompt) {
  const r = spawnSync('powershell.exe',['-NoProfile','-Command',
    "$s=Read-Host '"+prompt+"' -AsSecureString; [Console]::Write(([System.Net.NetworkCredential]::new('',$s)).Password)"],
    {stdio:['inherit','pipe','inherit'],encoding:'utf8'});
  if (r.status!==0 || !r.stdout) throw Error('Input required');
  return r.stdout;
}
let db,listener,started=false,closing=false;
async function stop(){
  if(closing) return;
  closing=true;
  if(listener?.listening) await new Promise(resolve=>listener.close(resolve));
  if(db) await db.end();
  if(started) pg('pg_ctl',['-D',data,'-m','fast','-w','stop']);
}
async function main(){
  fs.mkdirSync(dir,{recursive:true});
  const password=process.env.PPDK_DEMO_DB_PASSWORD || readPrivate('Private demo database passphrase (12+ ASCII characters, reuse next time)');
  if(!/^[ -~]{12,100}$/.test(password)) throw Error('Invalid passphrase length');
  const pin=process.env.SUN_PIN || readPrivate('Choose a 4 digit demo PIN for Sun');
  if(!/^\d{4}$/.test(pin)) throw Error('Use four digits');
  if(!fs.existsSync(path.join(data,'PG_VERSION'))){
    const file=path.join(dir,crypto.randomUUID()+'.tmp');
    fs.writeFileSync(file,password+'\n',{flag:'wx',mode:0o600});
    try {
      pg('initdb',['-D',data,'-U','ppdk','-A','scram-sha-256','--pwfile='+file,'--locale=C','-E','UTF8']);
    } finally { fs.unlinkSync(file); }
  }
  pg('pg_ctl',['-D',data,'-l',path.join(dir,'postgres.log'),'-o','-h 127.0.0.1 -p 55494','-w','start']);
  started=true;
  db=new Pool({host:'127.0.0.1',port:55494,database:'postgres',user:'ppdk',password});
  const client=await db.connect();
  try {
    await client.query(fs.readFileSync(path.resolve(__dirname,'../database/migrations/001_ppdk.sql'),'utf8'));
    await seed(client,{SUN_PIN:pin,MOON_PIN:process.env.MOON_PIN||String(crypto.randomInt(1000,10000)),
      TEACHER_PASSWORD:process.env.TEACHER_PASSWORD||crypto.randomUUID(),
      SECOND_TEACHER_PASSWORD:process.env.SECOND_TEACHER_PASSWORD||crypto.randomUUID(),
      ADMIN_PASSWORD:process.env.ADMIN_PASSWORD||crypto.randomUUID()});
  } finally { client.release(true); }
  listener=makeApp(db,crypto.randomBytes(32).toString('hex')).listen(3000,'127.0.0.1');
  await require('node:events').once(listener,'listening');
  console.log('Sun / child1 ready at http://127.0.0.1:3000/api/health. Ctrl+C stops the demo.');
  process.once('SIGINT',()=>stop().catch(()=>{process.exitCode=1;}));
  process.once('SIGTERM',()=>stop().catch(()=>{process.exitCode=1;}));
  if(process.connected) process.once('disconnect',()=>stop().catch(()=>{process.exitCode=1;}));
}
main().catch(async error=>{
  console.error('Demo startup failed. Check the passphrase, PostgreSQL 18 and ports 55494/3000.',error.code||'');
  process.exitCode=1;
  await stop();
});
