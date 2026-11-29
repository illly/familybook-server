param([switch]$EditAi)
$ErrorActionPreference = 'Stop'
Push-Location -LiteralPath $PSScriptRoot
try {
    docker compose version
    if ($LASTEXITCODE -ne 0) { throw 'Start Docker Desktop and try again.' }
    function Edit-AiKeys {
        if (& (Join-Path $PSScriptRoot 'ai-keys.ps1') -Edit) {
            & (Join-Path $PSScriptRoot 'manage.ps1') start
        } else { Write-Host 'No API keys changed.' }
    }
    if ($EditAi) { Edit-AiKeys; return }
    if ((Test-Path -LiteralPath '.env') -and -not [Console]::IsInputRedirected) {
        Write-Host @'
Existing Familybook installation detected.
1. Start or repair (keep settings)
2. Update Familybook only
3. Add or change AI keys
4. Set up Tailscale
5. Register automatic startup
6. Show status
0. Exit
'@
        switch (Read-Host 'Choose an action [0]') {
            '1' { & (Join-Path $PSScriptRoot 'manage.ps1') start }
            '2' { & (Join-Path $PSScriptRoot 'manage.ps1') update }
            '3' { Edit-AiKeys }
            '4' { & (Join-Path $PSScriptRoot 'tailscale-setup.ps1') }
            '5' { & (Join-Path $PSScriptRoot 'autostart.ps1') }
            '6' { & (Join-Path $PSScriptRoot 'manage.ps1') status }
            '0' {}
            '' {}
            default { throw 'Invalid choice. Nothing changed.' }
        }
        return
    }
    if (-not (Test-Path -LiteralPath '.env')) {
        $hostUrl = $env:FAMILYBOOK_EXISTING_URL
        if (-not $hostUrl) {
            try {
                $ping = Invoke-RestMethod -Uri 'http://127.0.0.1:2283/api/server/ping' -TimeoutSec 3
                if ($ping.res -eq 'pong') { $hostUrl = 'http://host.docker.internal:2283' }
            } catch { }
        }
        $ids = @(docker ps -a --filter 'label=com.docker.compose.service=immich-server' --format '{{.ID}}')
        if ($LASTEXITCODE -ne 0) { throw 'Cannot list Docker containers. Start Docker Desktop.' }
        if ($ids.Count -eq 0) {
            $ids = @(docker ps -a --filter 'name=^/immich_server$' --format '{{.ID}}')
            if ($LASTEXITCODE -ne 0) { throw 'Cannot list Docker containers.' }
        }
        $id = $env:FAMILYBOOK_EXISTING_IMMICH
        if (-not $id -and -not $env:FAMILYBOOK_EXISTING_URL) {
            if ($ids.Count -gt 1) { throw 'Multiple Immich containers: set FAMILYBOOK_EXISTING_IMMICH to the container name.' }
            if ($ids.Count -eq 1) { $id = $ids[0] }
        }
        if (-not $id -and -not $hostUrl -and $env:FAMILYBOOK_INSTALL_NEW -ne '1') {
            if ([Console]::IsInputRedirected) { throw 'Set FAMILYBOOK_INSTALL_NEW=1 for a new Immich, or set FAMILYBOOK_EXISTING_URL.' }
            $installed = Read-Host 'Is Immich already installed on this PC? [y/n]'
            if ($installed -in 'y','yes') {
                $port = Read-Host 'Immich port on this PC [2283]'
                if (-not $port) { $port = '2283' }
                if ($port -notmatch '^[0-9]{1,5}$' -or [int]$port -lt 1 -or [int]$port -gt 65535) { throw 'Enter a port from 1 to 65535.' }
                $hostUrl = "http://host.docker.internal:$port"
            } elseif ($installed -notin 'n','no') {
                throw 'Answer y or n. No services were started.'
            }
        }
        if ($id) {
            if ($id -notmatch '^[a-zA-Z0-9_][a-zA-Z0-9_.-]*$') { throw 'Invalid Immich container name.' }
            $name = docker inspect --format '{{if .State.Running}}{{.Name}}{{end}}' $id
            if ($LASTEXITCODE -ne 0 -or -not $name) { throw 'Start the existing Immich container first.' }
            $networks = @(docker inspect --format '{{range $name, $_ := .NetworkSettings.Networks}}{{println $name}}{{end}}' $id | Where-Object { $_.Trim() })
            if ($LASTEXITCODE -ne 0) { throw 'Cannot inspect the Immich Docker network.' }
            $network = $env:FAMILYBOOK_EXISTING_NETWORK
            if (-not $network -and $networks.Count -eq 1) { $network = $networks[0] }
            if ($network -notmatch '^[a-zA-Z0-9_.-]+$' -or $network -in 'bridge','host','none' -or $network -notin $networks) {
                throw 'Choose an Immich Docker network with FAMILYBOOK_EXISTING_NETWORK.'
            }
            $name = $name.TrimStart('/')
            $config = "FAMILYBOOK_INSTALL_MODE=existing`nEXISTING_IMMICH_NETWORK=$network`nIMMICH_URL=http://${name}:2283`nFAMILYBOOK_BIND=127.0.0.1`n"
            Write-Host "Using existing Immich container: $name"
        } elseif ($hostUrl) {
            if ($hostUrl -notmatch '^https?://[a-zA-Z0-9_./:\[\]-]+$') { throw 'Use an HTTP(S) Immich origin without credentials or query parameters.' }
            $config = "FAMILYBOOK_INSTALL_MODE=host`nIMMICH_URL=$($hostUrl.TrimEnd('/'))`nFAMILYBOOK_BIND=127.0.0.1`n"
            Write-Host 'Using existing Immich on the host.'
        } else {
            $bytes = New-Object byte[] 24
            $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
            try { $rng.GetBytes($bytes) } finally { $rng.Dispose() }
            $password = ([BitConverter]::ToString($bytes)).Replace('-', '').ToLowerInvariant()
            $config = [System.IO.File]::ReadAllText((Join-Path $PSScriptRoot '.env.example')).Replace('__GENERATE_DB_PASSWORD__', $password)
        }
        $output = [System.IO.File]::Open((Join-Path $PSScriptRoot '.env'), [System.IO.FileMode]::CreateNew)
        try {
            $data = [System.Text.Encoding]::UTF8.GetBytes($config)
            $output.Write($data, 0, $data.Length)
        } finally { $output.Dispose() }
    }
    & (Join-Path $PSScriptRoot 'ai-keys.ps1')
    & (Join-Path $PSScriptRoot 'manage.ps1') start
    try { & (Join-Path $PSScriptRoot 'register-start-menu.ps1') }
    catch { Write-Host 'Start menu registration could not complete. Familybook is still installed.' }
    if (Select-String -LiteralPath '.env' -Pattern '^FAMILYBOOK_INSTALL_MODE=' -Quiet) {
        & (Join-Path $PSScriptRoot 'manage.ps1') setup
    } else {
        Write-Host 'First: open Immich at http://localhost:2283 and create your administrator account.'
    }
    & (Join-Path $PSScriptRoot 'tailscale-setup.ps1')
    try { & (Join-Path $PSScriptRoot 'autostart.ps1') }
    catch { Write-Host 'Automatic startup was not registered. Familybook is still installed. Check Task Scheduler permissions.' }
} finally { Pop-Location }
