$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
& matlab -batch "run('RUN_P1.m')"
exit $LASTEXITCODE
