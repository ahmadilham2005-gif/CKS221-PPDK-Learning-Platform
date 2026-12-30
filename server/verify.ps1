# Run from a fresh PowerShell session. Uses only a newly created local QA cluster.
param([string]$PgBin = 'C:\Program Files\PostgreSQL\18\bin', [switch]$SqlOnly)
$ErrorActionPreference='Stop'
$previous=@{}
foreach ($key in 'PATH','PGHOST','PGUSER','PGPORT','PGPASSWORD','PGDATABASE','PPDK_PSQL_TEST','TEST_DATABASE_URL') {
  $previous[$key]=[Environment]::GetEnvironmentVariable($key)
}
$root=Join-Path $PSScriptRoot ('ppdk-'+[guid]::NewGuid().ToString('N'))
$data=Join-Path $root 'cluster'
$started=$false
function Invoke-Checked([string]$tool,[string[]]$arguments) {
  & $tool @arguments
  if ($LASTEXITCODE -ne 0) { throw "$tool failed ($LASTEXITCODE)" }
}
Push-Location $PSScriptRoot
try {
  $env:PATH="$PgBin;$env:PATH"
  foreach ($tool in 'node','psql','initdb','pg_ctl') { Get-Command $tool | Out-Null }
  if (!$SqlOnly) {
    Invoke-Checked 'npm.cmd' @('install','--ignore-scripts','--no-fund','--no-audit')
    Invoke-Checked 'npm.cmd' @('ls','--depth=0')
  }
  $env:PGHOST='127.0.0.1'
  $env:PGUSER='ppdk'
  $env:PGDATABASE='postgres'
  $env:PGPORT=[string](Get-Random -Minimum 50000 -Maximum 59000)
  $env:PGPASSWORD=[guid]::NewGuid().ToString('N')+[guid]::NewGuid().ToString('N')
  New-Item -ItemType Directory -Path $root | Out-Null
  $pw=Join-Path $root 'init.txt'
  try {
    [IO.File]::WriteAllText($pw,$env:PGPASSWORD,[Text.Encoding]::ASCII)
    Invoke-Checked 'initdb' @('-D',$data,'-U','ppdk','-A','scram-sha-256',"--pwfile=$pw",'--locale=C','-E','UTF8','--no-sync','-c','max_connections=20','-c','shared_buffers=32MB')
  } finally { if (Test-Path -LiteralPath $pw) { Remove-Item -LiteralPath $pw } }
  # Wait only for pg_ctl, not the database process it launches.
  $log=Join-Path $root 'qa.log'
  $ctl=Start-Process -FilePath (Join-Path $PgBin 'pg_ctl.exe') -WindowStyle Hidden -PassThru -ArgumentList @('-D',('"'+$data+'"'),'-l',('"'+$log+'"'),'-o',('"'+("-h 127.0.0.1 -p $env:PGPORT")+'"'),'-w','start')
  $ctl.WaitForExit()
  if ($ctl.ExitCode -ne 0) { throw 'Disposable PostgreSQL startup failed' }
  $started=$true
  $env:PPDK_PSQL_TEST='1'
  $env:TEST_DATABASE_URL=$null
  if (!$SqlOnly) { $env:TEST_DATABASE_URL="postgresql://ppdk:$env:PGPASSWORD@127.0.0.1:$env:PGPORT/postgres" }
  Invoke-Checked 'node' @('--test')
} finally {
  try {
    if ($started) { Invoke-Checked 'pg_ctl' @('-D',$data,'-w','stop') }
    if ((Test-Path -LiteralPath $root) -and ((Resolve-Path -LiteralPath $root).Path -eq $root) -and
        ((Split-Path $root -Leaf) -match '^ppdk-[0-9a-f]{32}$') -and
        !(Test-Path -LiteralPath (Join-Path $data 'postmaster.pid'))) {
      Remove-Item -LiteralPath $root -Recurse -Force
    }
  } finally {
    foreach ($key in $previous.Keys) { [Environment]::SetEnvironmentVariable($key,$previous[$key]) }
    Pop-Location
  }
}
