$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
& matlab -batch "run('RUN_ME.m')"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
