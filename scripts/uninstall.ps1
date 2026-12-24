# Valoria installer v1.0.0, based on the 157-vehicle pack by Politohh.
$ErrorActionPreference = 'Stop'
try {
    . (Join-Path $PSScriptRoot 'valoria.ps1')
    Invoke-Valoria -Action Uninstall
} catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}
