// Only the dedicated Group 9 tablet may receive the app.
const {spawn,spawnSync}=require('node:child_process');
const fs=require('node:fs');
const path=require('node:path');
const name='PPDK_Tablet_10_1';
const profile='10.1in WXGA (Tablet)';
const port='5574', serial='emulator-'+port;
const sdk=process.env.ANDROID_HOME || path.join(process.env.LOCALAPPDATA,'Android','Sdk');
const root=fs.existsSync('C:/workspace/PPDK-Tablet/avd/'+name+'.ini')
  ? 'C:/workspace/PPDK-Tablet' : path.join(process.env.LOCALAPPDATA,'PPDK-Tablet');
const avds=path.join(root,'avd');
const env={...process.env,ANDROID_HOME:sdk,ANDROID_AVD_HOME:avds};
const adbPath=path.join(sdk,'platform-tools','adb.exe');
function adb(...args){
  const r=spawnSync(adbPath,args,{encoding:'utf8',timeout:8000,windowsHide:true});
  return r.status===0?r.stdout.trim():'';
}
function checkProfile(){
  const file=path.join(avds,name+'.avd','config.ini');
  if(!fs.existsSync(file)){
    fs.mkdirSync(avds,{recursive:true});
    const manager=path.join(sdk,'cmdline-tools','latest','bin','avdmanager.bat');
    if(!fs.existsSync(manager)) throw Error('Install Android SDK command-line tools first.');
    if(!env.JAVA_HOME) env.JAVA_HOME='C:/Program Files/Android/Android Studio/jbr';
    const create=spawnSync('cmd.exe',['/d','/c','avdmanager.bat create avd -n '+name+
      ' -k "system-images;android-37.0;google_apis_playstore;x86_64" -d "'+profile+'"'],
      {cwd:path.dirname(manager),env,input:'no\r\n',stdio:['pipe','inherit','inherit']});
    if(create.status!==0) throw Error('Check the API 37.0 Google Play x86_64 SDK image.');
    const config=fs.readFileSync(file,'utf8').replace(/^hw.initialOrientation=.*/m,'hw.initialOrientation=landscape')
      .replace(/^hw.ramSize=.*/m,'hw.ramSize=3072').replace(/^hw.gpu.enabled=no/m,'hw.gpu.enabled=yes');
    fs.writeFileSync(file,config);
  }
  const settings=Object.fromEntries(fs.readFileSync(file,'utf8').split(/\r?\n/).map(line=>line.split('=')));
  for(const [key,value] of Object.entries({'hw.device.name':profile,'hw.lcd.width':'1280',
    'hw.lcd.height':'800','hw.lcd.density':'160','hw.initialOrientation':'landscape'})){
    if(settings[key]!==value) throw Error('Unexpected tablet setting: '+key);
  }
  console.log(name,profile,'1280 x 800 landscape, 160 dpi');
}
async function start(){
  checkProfile();
  if(process.argv.includes('--check')) return;
  if(!fs.existsSync(adbPath)) throw Error('Install Android SDK platform-tools.');
  const query=(...args)=>adb('-s',serial,...args);
  if(!adb('devices').split(/\r?\n/).some(line=>line.startsWith(serial+'\t'))){
    const args=['-avd',name,'-port',port,'-no-snapshot','-no-boot-anim','-gpu','auto'];
    if(process.argv.includes('--software')){
      env.ANDROID_I_WANT_MY_TCG='yes';
      args.push('-accel','off');
    }
    const log=fs.openSync(path.join(root,'tablet-boot.log'),'w');
    const proc=spawn(path.join(sdk,'emulator','emulator.exe'),args,{env,detached:true,stdio:['ignore',log,log]});
    fs.closeSync(log);
    await require('node:events').once(proc,'spawn');
    proc.unref();
    console.log('Emulator log:',path.join(root,'tablet-boot.log'));
    await new Promise(resolve=>setTimeout(resolve,5000));
    if(proc.exitCode!==null && proc.exitCode!==0 && query('get-state')!=='device')
      throw Error('Tablet failed to start. Check tablet-boot.log or try RunAndroid.cmd --software.');
  }
  console.log('Waiting for the tablet to boot on '+serial+' ...');
  const end=Date.now()+600000;
  while(Date.now()<end){
    if(query('get-state')==='device' && query('shell','getprop','sys.boot_completed')==='1'){
      // Console startup messages can precede the AVD name. Prefer Android's boot property.
      const property=query('shell','getprop','ro.boot.qemu.avd_name');
      const active=property || query('emu','avd','name').split(/[\r\n]+/)
        .map(line=>line.trim()).filter(line=>line && line!=='OK').pop();
      if(active && active!==name) throw Error('Another emulator or unexpected ADB response on port 5574: '+active.slice(0,90)+'. No app installed.');
      if(active===name){
        console.log('Verified tablet:',active);
        const size=query('shell','wm','size'),density=query('shell','wm','density');
        console.log(size,density);
        if(!/^Physical size: 1280x800$/.test(size) || !/^Physical density: 160$/.test(density))
          throw Error('Unexpected display settings. Check the tablet profile.');
        return;
      }
    }
    await new Promise(resolve=>setTimeout(resolve,3000));
  }
  throw Error('Boot timed out. Check Android acceleration or try RunAndroid.cmd --software.');
}
start().catch(e=>{console.error(e.message);process.exitCode=1;});
