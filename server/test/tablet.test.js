const test = require('node:test');
const assert = require('node:assert/strict');
const {spawnSync} = require('node:child_process');
const path = require('node:path');

// Isolated ADB and filesystem responses for the Windows launcher selection logic.
function run(device, size, density, property='') {
  const source = `
    const cp = require('node:child_process');
    const fs = require('node:fs');
    const file = require.resolve('./tablet.js');
    const read = fs.readFileSync;
    fs.existsSync = () => true;
    fs.readFileSync = (p,...args) => String(p).endsWith('config.ini')
      ? 'hw.device.name=10.1in WXGA (Tablet)\\nhw.lcd.width=1280\\nhw.lcd.height=800\\nhw.lcd.density=160\\nhw.initialOrientation=landscape'
      : read(p,...args);
    cp.spawnSync = (_,args) => {
      if(args.join(' ')==='-s emulator-5574 shell getprop ro.boot.qemu.avd_name')
        return {status:0,stdout:process.env.PROPERTY_TEST};
      const responses = {
        'devices':'emulator-5554\\tdevice\\nemulator-5574\\tdevice',
        '-s emulator-5574 get-state':'device',
        '-s emulator-5574 emu avd name':process.env.NAME_TEST,
        '-s emulator-5574 shell getprop sys.boot_completed':'1',
        '-s emulator-5574 shell wm size':process.env.SIZE_TEST,
        '-s emulator-5574 shell wm density':process.env.DENSITY_TEST,
      };
      const stdout=responses[args.join(' ')];
      if(!stdout) throw Error('Unexpected ADB command');
      return {status:0,stdout};
    };
    require(file);
  `;
  return spawnSync(process.execPath,['-e',source],{cwd:path.resolve(__dirname,'..'),
    timeout:5000,encoding:'utf8',env:{...process.env,PROPERTY_TEST:property,NAME_TEST:device,SIZE_TEST:size,DENSITY_TEST:density}});
}
test('launcher accepts the tablet alongside a phone and rejects wrong targets (ADB doubles)',()=>{
  const tablet='PPDK_Tablet_10_1', size='Physical size: 1280x800', density='Physical density: 160';
  const good=run(tablet,size,density);
  assert.equal(good.status,0,good.stderr);
  assert.equal(run('console startup\r\n'+tablet+'\r\nOK',size,density).status,0);
  assert.equal(run('console unavailable',size,density,tablet).status,0);
  assert.match(run(tablet,size,density,'Medium_Phone').stderr,/Another emulator/);
  assert.match(run('Medium_Phone',size,density).stderr,/Another emulator/);
  assert.match(run(tablet,'Physical size: 800x1280',density).stderr,/Unexpected display/);
  assert.match(run(tablet,size,'Physical density: 320').stderr,/Unexpected display/);
});
