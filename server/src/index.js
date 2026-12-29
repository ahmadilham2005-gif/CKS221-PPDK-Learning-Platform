const app=require('express')();
app.use(require('express').json());
app.get('/api/health',(_,res)=>res.json({ok:true}));
app.listen(process.env.PORT||3000,'127.0.0.1');
