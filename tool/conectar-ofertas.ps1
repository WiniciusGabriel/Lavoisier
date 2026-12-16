$ErrorActionPreference = 'Stop'
$raiz = Split-Path -Parent $PSScriptRoot
$adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
if (!(Test-Path (Join-Path $raiz 'backend\.env'))) { throw 'Configure backend/.env primeiro.' }
if (!(Get-NetTCPConnection -State Listen -LocalPort 3000 -ErrorAction SilentlyContinue)) {
    Start-Process node -WorkingDirectory $raiz -ArgumentList 'backend/server.js' -WindowStyle Hidden
    Start-Sleep -Seconds 2
}
node -e "fetch('http://127.0.0.1:3000/api/status').then(r=>r.json()).then(d=>process.exit(d.servico==='lavoisier-express'?0:1))"
if ($LASTEXITCODE -ne 0) { throw 'Confira o servidor na porta 3000.' }
& $adb -d reverse tcp:3000 tcp:3000
if ($LASTEXITCODE -ne 0) { throw 'Conecte um celular com depuracao USB autorizada.' }
Write-Output 'Conectado. Abra http://127.0.0.1:3000/painel e toque em Onde comprar? no Lavoisier.'
