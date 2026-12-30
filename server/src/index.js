const express = require('express');
function createApp(db,key) {
  // pg removes broken idle clients. Handle the notification so Node stays
  // alive and the next request can obtain a fresh connection after restart.
  db.on('error', () => console.warn('PostgreSQL idle connection lost.'));
  const app = express();
  app.disable('x-powered-by');
  app.use(express.json({limit:'8kb'}));
  const repo = require('./repositories/pg')(db);
  const service = require('./services/api')(repo,require('bcryptjs'),require('jsonwebtoken'),key);
  require('./routes/api')(app,service);
  return app;
}
module.exports = createApp;
if (require.main === module) {
  if (!process.env.DATABASE_URL) throw Error('Set DATABASE_URL');
  const db = new (require('pg').Pool)({connectionString:process.env.DATABASE_URL});
  createApp(db,process.env.JWT_SECRET).listen(process.env.PORT||3000,'127.0.0.1');
}
