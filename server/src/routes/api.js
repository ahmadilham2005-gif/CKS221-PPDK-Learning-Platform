module.exports = (app,service) => {
  const controller = require('../controllers/api')(service);
  const allow = role => (req,res,next) => {
    req.userId = service.authenticate(req.headers.authorization,role);
    next();
  };
  app.get('/api/health',(_,res)=>res.json({ok:true}));
  app.post('/api/login',controller.login);
  app.post('/api/progress',allow('child'),controller.progress);
  app.get('/api/teacher/reports',allow('teacher'),controller.reports);
  app.get('/api/admin',allow('admin'),controller.admin);
  app.use((error,req,res,next) => {
    const unavailable = /^(08[A-Z0-9]{3}|57P0[123]|ECONNREFUSED|ECONNRESET|EPIPE|ETIMEDOUT|EHOSTUNREACH|ENETUNREACH)$/.test(error.code || '') ||
      /^Connection terminated/.test(error.message || '');
    if (unavailable) {
      return res.set('Retry-After','3').status(503).json({error:'Service Unavailable'});
    }
    const status = error.http || (error.type==='entity.parse.failed' ? 400 :
      error.type==='entity.too.large' ? 413 : 500);
    res.status(status).json({error:require('node:http').STATUS_CODES[status]});
  });
};
