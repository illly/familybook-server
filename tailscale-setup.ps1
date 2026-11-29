$ErrorActionPreference = 'Stop'
if ([Console]::IsInputRedirected) { return }
if ((Read-Host 'Set up optional private access with Tailscale? [y/N]') -notin 'y','yes') { return }

$cli = Join-Path $env:ProgramFiles 'Tailscale\tailscale.exe'
if (-not (Get-Command tailscale.exe -ErrorAction SilentlyContinue) -and -not (Test-Path -LiteralPath $cli) -and
    (Get-Command winget.exe -ErrorAction SilentlyContinue)) {
    if ((Read-Host 'Install Tailscale via Windows Package Manager? [y/N]') -in 'y','yes') {
        winget.exe install --exact --id Tailscale.Tailscale --source winget
        if ($LASTEXITCODE -ne 0) { Write-Host 'Installation did not finish. Use the official download below.' }
    }
}
Write-Host 'Official installation: https://tailscale.com/download'
Write-Host 'Sign in on the server PC and the phone using Tailscale. Do not paste any Tailscale key here.'
Write-Host 'Instructions: https://tailscale.com/kb/1312/serve'
$command = Get-Command tailscale.exe -ErrorAction SilentlyContinue
if ($command) { $cli = $command.Source }
if (-not (Test-Path -LiteralPath $cli)) {
    Write-Host 'After you install and sign in, run tailscale-setup.ps1 again.'
    return
}
Write-Host 'Serve shares Familybook with devices allowed by your Tailscale network rules, not with the public internet.'
if ((Read-Host 'Enable private HTTPS access for Familybook now? [y/N]') -notin 'y','yes') { return }
$current = & $cli serve status --json
if ($LASTEXITCODE -ne 0) { Write-Host 'Open Tailscale, sign in, then run this script again.'; return }
if ((($current -join '') -replace '\s','') -ne '{}') {
    Write-Host 'Existing or unrecognized Serve/Funnel settings. No Tailscale settings were changed.'
    return
}
& $cli serve --bg 2284
if ($LASTEXITCODE -ne 0) {
    Write-Host 'Serve could not start. Follow the login or HTTPS approval instructions above. For permission errors, retry in an administrator terminal.'
}
