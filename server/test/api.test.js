const test = require('node:test');
const assert = require('node:assert/strict');
const {randomUUID} = require('node:crypto');
const makeService = require('../src/services/api');
const pin = randomUUID();
const bcrypt = {hashSync:()=>'',compare:async (value,hash)=>value===pin && hash==='fixture'};
const jwt = {
  sign:({role})=>role,
  verify:role=>{
    if (role==='invalid') throw Error();
    return {role,sub:'child1',exp:Math.floor(Date.now()/1000)+60};
  }
};
const repo = {
  account:async name=> name==='child1' && {id:name,role:'child',password_hash:'fixture'},
  save:(userId,payload,points)=>({userId,points})
};
const service = makeService(repo,bcrypt,jwt,randomUUID());
test('login mapping and failed credentials (test doubles)',async ()=>{
  assert.deepEqual(await service.login({username:'child1',password:pin}),
    {userId:'child1',role:'child',token:'child'});
  await assert.rejects(service.login({username:'child1',password:'wrong'}),{http:401});
});
test('route guards with test verifier: 401 and both child 403s, teacher allowed',async ()=>{
  const routes = {};
  require('../src/routes/api')({get:(path,guard)=>routes[path]=guard,post(){},use(){}},service);
  const run = (path,authorization)=>{
    let allowed = false;
    routes['/api/'+path]({headers:{authorization}},null,()=>{ allowed=true; });
    return allowed;
  };
  for (const path of ['teacher/reports','admin']) {
    for (const header of [undefined,'Bearer invalid']) assert.throws(()=>run(path,header),{http:401});
    assert.throws(()=>run(path,'Bearer child'),{http:403});
  }
  assert.equal(run('teacher/reports','Bearer teacher'),true);
});
test('scoring ignores spoofed child and rejects malformed results',()=>{
  const payload = {attemptId:randomUUID(),userId:'other',activityId:'living',correct:4,total:4,durationMs:12};
  assert.deepEqual(service.progress('child1',payload),{userId:'child1',points:10});
  for (const bad of [{attemptId:'x'},{correct:5},{durationMs:-1},{total:2},{activityId:'unknown'}])
    assert.throws(()=>service.progress('child1',{...payload,...bad}),{http:400});
});
