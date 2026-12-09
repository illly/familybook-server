param(
    [Parameter(Mandatory=$true)]
    [ValidateSet('status','logs','setup','start','stop','restart','update')]
    [string]$Command
)
$ErrorActionPreference = 'Stop'
Push-Location -LiteralPath $PSScriptRoot
try {
    $compose = @('compose')
    if ((Test-Path -LiteralPath '.env') -and (Select-String -LiteralPath '.env' -Pattern '^FAMILYBOOK_INSTALL_MODE=existing$' -Quiet)) {
        $compose += @('-p', 'familybook-existing', '-f', 'compose.override.yaml', '-f', 'compose.existing.yaml')
    } elseif ((Test-Path -LiteralPath '.env') -and (Select-String -LiteralPath '.env' -Pattern '^FAMILYBOOK_INSTALL_MODE=host$' -Quiet)) {
        $compose += @('-p', 'familybook-existing', '-f', 'compose.override.yaml')
    }
    function Get-ComposeResult([string[]]$arguments) {
        $ErrorActionPreference = 'Continue'
        $output = docker @compose @arguments 2>&1
        @{ Code = $LASTEXITCODE; Text = ($output | Out-String).Trim() }
    }
    function Start-Compose([string[]]$arguments) {
        $result = Get-ComposeResult $arguments
        if ($result.Text) { Write-Host $result.Text }
        if ($result.Code -ne 0 -and $result.Text -match 'TLS handshake timeout|i/o timeout|connection reset by peer|temporary failure|unexpected EOF|network is unreachable') {
            Write-Host 'The image download or network connection was interrupted. Retrying once…'
            $result = Get-ComposeResult $arguments
            if ($result.Text) { Write-Host $result.Text }
        }
        if ($result.Code -eq 0) { return }
        $hint = switch -Regex ($result.Text) {
            'port is already allocated|address already in use|ports are not available' { 'A port is in use. Reuse an existing Immich or ask the PC administrator.'; break }
            'no space left|not enough space' { 'Docker or this disk is full. Free space without removing Immich volumes.'; break }
            'unauthorized|pull access denied|forbidden|manifest unknown' { 'The image is unavailable or needs access. Get the latest ZIP and check the public release status.'; break }
            'permission denied|cannot connect to the docker daemon' { 'Check Docker Desktop is running and your account can use it.'; break }
            default { 'See the Docker error shown above.' }
        }
        throw "$hint Your .env and data were kept."
    }
    function Wait-ForFamilybook([string]$Service = 'familybook') {
        $probe = @'
import json, os, sys, time, urllib.request
immich = sys.argv[1] == "immich"
name = "Immich" if immich else "Familybook"
url = os.environ["IMMICH_URL"].rstrip("/") + "/api/server/ping" if immich else "http://127.0.0.1:2284/api/ping"
deadline = time.monotonic() + (180 if immich else 60)
while time.monotonic() < deadline:
    try:
        with urllib.request.urlopen(url, timeout=2) as response:
            if response.status == 200 and (not immich or json.load(response).get("res") == "pong"):
                raise SystemExit(0)
    except (OSError, ValueError):
        pass
    time.sleep(2)
raise SystemExit(f"{name} did not answer in time.")
'@
        # Read from standard input so Windows PowerShell does not strip Python's quotes.
        Write-Host "Waiting for $Service to answer..."
        $probe | docker @compose exec -T familybook python - $Service
        if ($LASTEXITCODE -ne 0) { throw 'The server has not answered yet. Use manage.ps1 status and manage.ps1 logs. For a new Immich, also check docker compose logs immich-server. Do not share logs containing tokens.' }
    }
    switch ($Command) {
        'status' { docker @compose ps }
        'logs' { docker @compose logs --tail 100 familybook }
        'setup' {
            $logs = @(docker @compose logs --no-color familybook 2>&1)
            $links = @($logs | ForEach-Object {
                if ("$_" -match 'http://[^:]+:2284/setup\?token=([0-9A-Za-z_-]+)') { "http://localhost:2284/setup?token=$($Matches[1])" }
            })
            if ($links.Count -gt 0) { Write-Host $links[-1] }
            else { Write-Host 'No setup link yet. Wait a moment, or open Familybook if already configured.' }
        }
        'start' {
            if (-not (Test-Path -LiteralPath '.env')) { & (Join-Path $PSScriptRoot 'install.ps1'); return }
            Start-Compose @('config','--quiet')
            Start-Compose @('up','-d','--no-build')
            if (Select-String -LiteralPath '.env' -Pattern '^FAMILYBOOK_INSTALL_MODE=' -Quiet) {
                'import json, os, urllib.request; r = urllib.request.urlopen(os.environ["IMMICH_URL"].rstrip("/") + "/api/server/ping", timeout=5); assert json.load(r).get("res") == "pong"' | docker @compose exec -T familybook python -
                if ($LASTEXITCODE -ne 0) { throw 'Familybook cannot reach the existing Immich. Check IMMICH_URL and whether it accepts connections from Docker.' }
            } else {
                Wait-ForFamilybook immich
            }
            Wait-ForFamilybook
            Write-Host 'Familybook: http://localhost:2284. Setup link: .\manage.ps1 setup'
        }
        'stop' { docker @compose stop }
        'restart' { docker @compose restart }
        'update' {
            Start-Compose @('config','--quiet')
            Start-Compose @('pull','familybook')
            Start-Compose @('up','-d','--no-build','familybook')
            Wait-ForFamilybook
        }
    }
    if ($LASTEXITCODE -ne 0) { throw 'Docker Compose failed. See the messages above.' }
} finally { Pop-Location }
