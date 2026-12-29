const test=require('node:test'),assert=require('node:assert/strict'),reward=require('../src/services/reward');
for(const [id,n] of Object.entries({literacy:2,numeracy:2,living:4}))test(id,()=>{assert.equal(reward(id,n,n),10);assert.equal(reward(id,n-1,n),0);assert.throws(()=>reward(id,n+1,n));});
