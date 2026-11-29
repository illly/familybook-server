$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()

$root = $PSScriptRoot
$form = New-Object Windows.Forms.Form
$form.Text = 'Familybook Server'
$form.StartPosition = 'CenterScreen'
$form.ClientSize = New-Object Drawing.Size(530, 420)
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$body = New-Object Windows.Forms.FlowLayoutPanel
$body.Dock = 'Fill'
$body.FlowDirection = 'TopDown'
$body.WrapContents = $false
$body.Padding = New-Object Windows.Forms.Padding(20)
$form.Controls.Add($body)

function Show-Message($text) {
    [void][Windows.Forms.MessageBox]::Show($form, $text, 'Familybook Server')
}
function Invoke-Terminal($script, $action) {
    # Filenames and actions are fixed by the buttons; secrets are only read by the existing hidden prompt.
    $file = Join-Path $root $script
    Start-Process -WorkingDirectory $root -FilePath "$PSHOME\powershell.exe" -ArgumentList "-NoProfile -NoExit -ExecutionPolicy Bypass -File `"$file`" $action"
}
function Add-Label($text) {
    $label = New-Object Windows.Forms.Label
    $label.AutoSize = $false
    $label.Size = New-Object Drawing.Size(485, 53)
    $label.Text = $text
    $body.Controls.Add($label)
}
function Add-Button($text, [scriptblock]$handler) {
    $button = New-Object Windows.Forms.Button
    $button.Size = New-Object Drawing.Size(480, 35)
    $button.Text = $text
    $button.Add_Click($handler)
    $body.Controls.Add($button)
}
function Show-Setup {
    $body.Controls.Clear()
    if (-not (Test-Path -LiteralPath (Join-Path $root '.env'))) {
        Add-Label "Install Familybook on this PC. The installer checks Docker and looks for an existing Immich first."
        Add-Button 'Install Familybook' {
            $file = Join-Path $root 'install.cmd'
            Start-Process -FilePath $file -ArgumentList '--terminal' -WorkingDirectory $root
            Show-Message 'Complete the questions in the installer window. Then click Refresh here.'
        }
        Add-Button 'Refresh after installation' { Show-Setup }
    } else {
        Add-Label 'Familybook settings were found. Choose only the action you need.'
        Add-Button 'Start or repair' { Invoke-Terminal 'manage.ps1' 'start' }
        Add-Button 'Update Familybook' { Invoke-Terminal 'manage.ps1' 'update' }
        Add-Button 'AI keys' { Invoke-Terminal 'install.ps1' '-EditAi' }
        Add-Button 'Tailscale' { Invoke-Terminal 'tailscale-setup.ps1' '' }
        Add-Button 'Start automatically at sign-in' { Invoke-Terminal 'autostart.ps1' '' }
        Add-Button 'Status and management commands' { Invoke-Terminal 'install.ps1' '' }
        try { & (Join-Path $root 'register-start-menu.ps1') } catch { Show-Message $_.Exception.Message }
    }
    Add-Button 'Back' { Show-Home }
}
function Show-Home {
    $body.Controls.Clear()
    Add-Label 'Install or manage the local Familybook server, or open the web interface.'
    Add-Button 'Server installation and settings' { Show-Setup }
    Add-Button 'Open Familybook in the browser' {
        if (Test-Path -LiteralPath (Join-Path $root '.env')) { Start-Process 'http://localhost:2284' }
        else { Show-Message 'Install the server first using Server installation and settings.' }
    }
}
Show-Home
[void]$form.ShowDialog()
