$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath (Join-Path $PSScriptRoot '.env'))) { throw 'Install Familybook first.' }
$programs = [Environment]::GetFolderPath('Programs')
$path = Join-Path $programs 'Familybook Server.lnk'
$shell = New-Object -ComObject WScript.Shell
$target = Join-Path $PSScriptRoot 'wizard.ps1'
$shortcut = $shell.CreateShortcut($path)
$args = "-NoProfile -ExecutionPolicy Bypass -STA -File `"$target`""
if ((Test-Path -LiteralPath $path) -and $shortcut.Arguments -ne $args) {
    throw 'An existing Familybook Start menu shortcut points to another installation. It was not changed.'
}
$shortcut.TargetPath = "$PSHOME\powershell.exe"
$shortcut.Arguments = $args
$shortcut.WorkingDirectory = $PSScriptRoot
$shortcut.Save()
