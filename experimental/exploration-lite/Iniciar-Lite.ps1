[CmdletBinding()]
param([string]$SourceInstance, [string]$Destination, [string]$ArachnidJar,
      [string]$DownloadCache, [string[]]$PrismDataRoot, [switch]$NonInteractive)
$ErrorActionPreference = 'Stop'
try {
    & (Join-Path $PSScriptRoot 'Preparar-Lite.ps1') @PSBoundParameters
    exit 0
} catch {
    Write-Host ''
    Write-Host 'A preparacao nao foi concluida.' -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Yellow
    Write-Host 'A instancia original nao foi alterada. Envie uma foto desta mensagem ao Breno.'
    exit 1
}
