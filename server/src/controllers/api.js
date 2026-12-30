module.exports = service => ({
  login: async (req,res) => res.json(await service.login(req.body)),
  progress: async (req,res) => res.json(await service.progress(req.userId,req.body)),
  reports: async (req,res) => res.json(await service.reports(req.userId)),
  admin: (req,res) => res.json({userId:req.userId,role:'admin'})
});
