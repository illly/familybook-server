param([switch]$Edit)
$ErrorActionPreference = 'Stop'
if ([Console]::IsInputRedirected) { return }
$path = Join-Path $PSScriptRoot 'familybook-ai.env'
if ((Test-Path -LiteralPath $path) -and -not $Edit) { return }
if ((Read-Host 'Configure optional Gemini, OpenAI or Typecast API keys now? [y/N]') -notin 'y','yes') { return }

function Read-ProviderKey($label, $name, $url) {
    Write-Host "$label key: $url"
    $secret = Read-Host 'Paste the key (hidden), or press Enter to keep or skip' -AsSecureString
    if (-not $secret.Length) { $secret.Dispose(); return }
    $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secret)
    try {
        $key = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr)
        if ($key -match '^[a-zA-Z0-9_./+=-]+$') { "$name='$key'" }
        else { Write-Host "Invalid format for $label; skipped. Add it later if needed." }
    } finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
        $secret.Dispose()
    }
}

$values = @(
    Read-ProviderKey Gemini GEMINI_API_KEY 'https://aistudio.google.com/apikey'
    Read-ProviderKey OpenAI OPENAI_API_KEY 'https://platform.openai.com/api-keys'
    Read-ProviderKey Typecast TYPECAST_API_KEY 'https://studio.typecast.ai/developers/api'
)
if ($values.Count) {
    $existing = Test-Path -LiteralPath $path
    $outputPath = $path
    if ($existing) {
        if ((Get-Item -LiteralPath $path).Attributes -band [System.IO.FileAttributes]::ReparsePoint) { throw 'Edit the linked key file manually.' }
        $names = ($values | ForEach-Object { ($_ -split '=',2)[0] }) -join '|'
        $values = @([System.IO.File]::ReadAllLines($path) | Where-Object { $_ -notmatch "^\s*($names)\s*=" }) + $values
        $outputPath = Join-Path $PSScriptRoot ('.familybook-ai.' + [guid]::NewGuid())
    }
    $output = [System.IO.File]::Open($outputPath, [System.IO.FileMode]::CreateNew)
    try {
        $data = [System.Text.Encoding]::UTF8.GetBytes(($values -join "`n") + "`n")
        $output.Write($data, 0, $data.Length)
        [Array]::Clear($data, 0, $data.Length)
    } finally { $output.Dispose() }
    if ($existing) {
        try { [System.IO.File]::Replace($outputPath, $path, $null) }
        finally { if (Test-Path -LiteralPath $outputPath) { Remove-Item -LiteralPath $outputPath } }
    }
    Write-Host 'Optional keys saved locally for Familybook only.'
    if ($Edit) { return $true }
}
