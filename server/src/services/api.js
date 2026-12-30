const reward = require('./reward');
const fail = http => { throw Object.assign(new Error(), {http}); };
const uuid = /^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$/i;

module.exports = (repo, bcrypt, jwt, key) => {
  if (typeof key !== 'string' || Buffer.byteLength(key)<32) throw Error('Set JWT_SECRET (32+ random bytes)');
  const dummy = bcrypt.hashSync(require('node:crypto').randomUUID(),12);
  return {
    async login({username,password} = {}) {
      if (typeof username !== 'string' || !username || username.length>100 ||
          typeof password !== 'string' || !password || Buffer.byteLength(password)>72) fail(400);
      const user = await repo.account(username);
      const valid = await bcrypt.compare(password,user?.password_hash ?? dummy);
      if (!user || !valid) fail(401);
      const {id:userId,role} = user;
      const token = jwt.sign({role},key,{subject:userId,algorithm:'HS256',expiresIn:'30m'});
      return {token,userId,role};
    },
    authenticate(header,role) {
      const token = /^Bearer ([^\s]+)$/i.exec(header || '')?.[1];
      if (!token) fail(401);
      let claims;
      try { claims = jwt.verify(token,key,{algorithms:['HS256']}); }
      catch { fail(401); }
      if (typeof claims?.sub !== 'string' || !claims.sub || !Number.isInteger(claims.exp)
          || !['teacher','admin','child'].includes(claims.role)) fail(401);
      if (claims.role !== role) fail(403);
      return claims.sub;
    },
    progress(id,body = {}) {
      const {attemptId,activityId,correct,total,durationMs} = body;
      if (typeof attemptId !== 'string' || !uuid.test(attemptId) ||
          typeof activityId !== 'string' || !Number.isInteger(durationMs) ||
          durationMs<0 || durationMs>2147483647) fail(400);
      let points;
      try { points = reward(activityId,correct,total); }
      catch (error) { if (error instanceof RangeError) fail(400); throw error; }
      return repo.save(id,{attemptId,activityId,correct,total,durationMs},points);
    },
    reports: id => repo.reports(id)
  };
};
