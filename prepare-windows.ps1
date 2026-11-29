$ErrorActionPreference = 'Stop'

function Confirm-Install([string]$Question) {
    (Read-Host "$Question [y/N]") -in 'y','yes'
}

if (-not (Get-Command 'wsl.exe' -ErrorAction SilentlyContinue)) {
    Write-Host 'WSL is unavailable. Update Windows and see https://learn.microsoft.com/windows/wsl/install'
    exit 1
}
cmd.exe /d /c 'wsl.exe --status >nul 2>&1'
if ($LASTEXITCODE -ne 0) {
    if (-not (Confirm-Install 'Set up WSL 2 now? Windows may ask for administrator approval')) { exit 1 }
    $wsl = Start-Process -FilePath (Get-Command 'wsl.exe').Source -ArgumentList '--install','--no-distribution' -Verb RunAs -Wait -PassThru
    if ($wsl.ExitCode -notin 0,3010) { throw "WSL installation did not finish (exit $($wsl.ExitCode))." }
    Write-Host 'Restart Windows, then double-click install.cmd again.'
    exit 2
}

$docker = Get-Command 'docker.exe' -ErrorAction SilentlyContinue
$desktop = Join-Path $env:ProgramFiles 'Docker\Docker\Docker Desktop.exe'
if (-not $docker -and -not (Test-Path -LiteralPath $desktop)) {
    if (-not (Get-Command 'winget.exe' -ErrorAction SilentlyContinue)) {
        Write-Host 'Install Docker Desktop from https://docs.docker.com/desktop/setup/install/windows-install/ and reopen install.cmd.'
        exit 1
    }
    if (-not (Confirm-Install 'Install Docker Desktop via Windows Package Manager?')) { exit 1 }
    winget.exe install --exact --id Docker.DockerDesktop --source winget
    if ($LASTEXITCODE -ne 0) { throw 'Docker Desktop installation did not finish.' }
    Write-Host 'Open Docker Desktop, finish its setup, then double-click install.cmd again.'
    exit 2
}

if (-not $docker) {
    Write-Host 'Docker Desktop is installed. Open it, then reopen install.cmd. Restart Windows if Docker is still not found.'
    exit 2
}
$containerOS = cmd.exe /d /c 'docker.exe info --format "{{.OSType}}" 2>nul'
if ($LASTEXITCODE -ne 0) {
    if (Test-Path -LiteralPath $desktop) { Start-Process -FilePath $desktop }
    Write-Host 'Wait for Docker Desktop to finish starting, then double-click install.cmd again.'
    exit 2
}
if ($containerOS -ne 'linux') {
    Write-Host 'Switch Docker Desktop to Linux containers, then double-click install.cmd again.'
    exit 1
}
