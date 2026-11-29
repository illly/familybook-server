$ErrorActionPreference = 'Stop'
$desktop = Join-Path $env:ProgramFiles 'Docker\Docker\Docker Desktop.exe'
for ($i = 0; $i -lt 60; $i++) {
    if (Get-Command docker.exe -ErrorAction SilentlyContinue) {
        cmd.exe /d /c 'docker.exe info >nul 2>&1'
        if ($LASTEXITCODE -eq 0) {
            & (Join-Path $PSScriptRoot 'manage.ps1') start
            return
        }
    }
    if ($i -eq 0 -and (Test-Path -LiteralPath $desktop) -and -not (Get-Process 'Docker Desktop' -ErrorAction SilentlyContinue)) {
        Start-Process -FilePath $desktop
    }
    Start-Sleep -Seconds 5
}
throw 'Docker did not start in time. Start Docker Desktop manually and retry.'
