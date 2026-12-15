param([Parameter(Mandatory=$true)][string]$Game)
$ErrorActionPreference = 'Stop'
$mc = [IO.Path]::GetFullPath($Game)
$instance = Split-Path -Parent $mc
if (!(Test-Path -LiteralPath (Join-Path $mc 'mods') -PathType Container)) { throw 'Instancia Import2 nao encontrada.' }
if (@(Get-Process -Name java,javaw -ErrorAction SilentlyContinue).Count) { throw 'Feche o Minecraft e outros processos Java antes de continuar.' }
$breeding = @(Get-ChildItem -LiteralPath (Join-Path $mc 'mods') -File -Filter 'justenoughbreeding*.jar')
if ($breeding.Count -ne 1 -or $breeding[0].Name -ne 'justenoughbreeding-forge-1.20.x-1.4.1.jar') { throw 'R0 nao confirmado. Mantenha Just Enough Breeding 1.4.1 antes de aplicar.' }
# Read an object rather than a top-level array for Windows PowerShell 5.1.
$document = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'manifest.json') -Raw | ConvertFrom-Json
if ($null -eq $document -or $document.schema -ne 1 -or $null -eq $document.patches) { throw 'Manifesto invalido. Extraia o pacote Completo.' }
$manifest = @($document.patches)
if ($manifest.Count -ne 5) { throw ('Manifesto invalido: esperados 5 registros, encontrados ' + $manifest.Count) }
Write-Host 'Manifesto: 5 registros carregados.' -ForegroundColor Green
$allowed = @('Scaring_The_Scarecrows_1.20.1.zip','Supplementaries Compat 1.0.zip','Farmer''s Delight Cutting Compat 1.0.zip','Quark_Corundumless_Corundum.zip','VB-MobVariantCompat1.4.1.zip')
$pending = @()
$seen = @{}
foreach ($m in $manifest) {
    if ($allowed -notcontains $m.name -or $m.before -notmatch '^[0-9A-F]{64}$' -or $m.after -notmatch '^[0-9A-F]{64}$') { throw 'Registro invalido.' }
    if ($seen.ContainsKey($m.name)) { throw 'Registro duplicado no manifesto.' }
    $seen[$m.name] = $true
    $src = Join-Path (Join-Path $PSScriptRoot 'patches') $m.name
    if ((Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash -ne $m.after) { throw "Patch invalido: $($m.name)" }
    foreach ($folder in @('config','defaultconfigs')) {
        $rel = Join-Path (Join-Path $folder 'paxi\datapacks') $m.name
        $dst = Join-Path $mc $rel
        if (!(Test-Path -LiteralPath $dst -PathType Leaf)) { throw "Arquivo ausente: $rel" }
        $h = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
        if ($h -eq $m.after) { Write-Host "Ja corrigido: $rel"; continue }
        if ($h -ne $m.before) { throw "Arquivo diferente do auditado: $rel. Nenhum arquivo foi alterado." }
        $pending += [pscustomobject]@{Rel=$rel; Source=$src; Dest=$dst; Before=$m.before; After=$m.after}
    }
}
if (!$pending.Count) { Write-Host 'Todos os patches ja aplicados.' -ForegroundColor Green; exit 0 }
$backup = Join-Path $instance ('Backup-Stability-Completo-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
foreach ($p in $pending) {
    $b = Join-Path $backup $p.Rel
    [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($b)) | Out-Null
    [IO.File]::Copy($p.Dest,$b,$false)
    if ((Get-FileHash -LiteralPath $b -Algorithm SHA256).Hash -ne $p.Before) { throw 'Falha ao validar backup. Nenhum patch aplicado.' }
}
$applied = @()
try {
    foreach ($p in $pending) {
        if ((Get-FileHash -LiteralPath $p.Dest -Algorithm SHA256).Hash -ne $p.Before) { throw "Arquivo alterado durante a operacao: $($p.Rel)" }
        $applied += $p
        [IO.File]::Copy($p.Source,$p.Dest,$true)
        if ((Get-FileHash -LiteralPath $p.Dest -Algorithm SHA256).Hash -ne $p.After) { throw "Falha de integridade: $($p.Rel)" }
        Write-Host "Corrigido: $($p.Rel)" -ForegroundColor Green
    }
} catch {
    $err = $_
    foreach ($p in $applied) {
        try { [IO.File]::Copy((Join-Path $backup $p.Rel),$p.Dest,$true) }
        catch { Write-Warning "Falha ao restaurar $($p.Rel); backup: $backup" }
    }
    throw $err
}
Write-Host "Backup dos originais: $backup" -ForegroundColor Cyan
Write-Host 'Patches cumulativos aplicados. Teste em mundo novo, sem alterar a instancia original.' -ForegroundColor Green
