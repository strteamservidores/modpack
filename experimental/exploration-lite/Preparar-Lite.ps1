[CmdletBinding()]
param(
    [string]$SourceInstance,
    [string]$Destination,
    [string]$ArachnidJar,
    [string]$DownloadCache,
    [string[]]$PrismDataRoot,
    [switch]$NonInteractive
)
$ErrorActionPreference = 'Stop'
$manifest = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'manifest.json') -Raw -Encoding UTF8 | ConvertFrom-Json
. (Join-Path $PSScriptRoot 'Installer-Helpers.ps1')
if (-not $SourceInstance) {
    $roots = @(Get-PrismInstanceRoots -DataRoots $PrismDataRoot)
    $candidates = @(Find-LiteInstances -Roots $roots -Manifest $manifest)
    $SourceInstance = Select-LiteInstance -Candidates $candidates -NonInteractive:$NonInteractive
}
$sourceRoot = (Resolve-Path -LiteralPath $SourceInstance.Trim().Trim('"')).Path.TrimEnd('\')
if ((Test-Path -LiteralPath (Join-Path $sourceRoot 'mods')) -and (Test-Path -LiteralPath (Join-Path (Split-Path $sourceRoot -Parent) 'mmc-pack.json'))) { $sourceRoot = Split-Path $sourceRoot -Parent }
if (-not (Test-Path -LiteralPath (Join-Path $sourceRoot 'mmc-pack.json'))) { throw 'Escolha a pasta da instancia, que contem mmc-pack.json e instance.cfg.' }
$sourceGame = Get-LiteGameDirectory $sourceRoot
if (-not $sourceGame) { throw 'Pasta mods nao encontrada.' }
if (Confirm-LiteTarget $sourceGame $manifest) {
    Write-Host 'PRONTO: esta instancia ja tem todos os mods e correcoes desta selecao.' -ForegroundColor Green
    Write-Host ('Pode jogar na instancia: '+$sourceRoot)
    Write-Host 'Nenhum mundo, configuracao ou arquivo foi alterado. Nao precisa reinstalar.'
    return
}
if (-not $Destination) { $Destination = Join-Path (Split-Path $sourceRoot -Parent) ('AdventurePlus-Exploracao-Lite-'+$manifest.version) }
$targetRoot = [IO.Path]::GetFullPath($Destination).TrimEnd('\')
if ($targetRoot.Equals($sourceRoot,[StringComparison]::OrdinalIgnoreCase) -or $targetRoot.StartsWith($sourceRoot+'\',[StringComparison]::OrdinalIgnoreCase) -or $sourceRoot.StartsWith($targetRoot+'\',[StringComparison]::OrdinalIgnoreCase)) { throw 'A copia precisa ficar fora da pasta original.' }
if (Test-Path -LiteralPath $targetRoot) {
    $existingGame = Get-LiteGameDirectory $targetRoot
    if ($existingGame -and (Confirm-LiteTarget $existingGame $manifest)) {
        Write-Host ('PRONTO: a copia ja esta instalada em '+$targetRoot) -ForegroundColor Green
        Write-Host 'Seus mundos e configuracoes foram preservados. Nao precisa reinstalar.'
        return
    }
    throw 'O destino ja existe e nao corresponde a uma instalacao concluida. Nada foi sobrescrito; envie esta mensagem ao Breno.'
}
# Abort if a world in the source is currently open. Opening the lock never truncates it.
foreach ($lock in Get-ChildItem -LiteralPath $sourceGame -Filter session.lock -Recurse -File -ErrorAction SilentlyContinue) {
    try { $handle = [IO.File]::Open($lock.FullName,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::None); $handle.Dispose() }
    catch { throw 'Feche o Minecraft antes de copiar os mundos.' }
}
Write-Host 'Conferindo a base. Nenhum arquivo original sera alterado.'
$sourceMods = Join-Path $sourceGame 'mods'
$sourceFiles = @(Get-ChildItem -LiteralPath $sourceMods -Filter '*.jar' -File)
$known = @{}; foreach ($entry in $manifest.base) { $known[$entry.filename] = $entry }
foreach ($entry in $manifest.base) {
    $path = Join-Path $sourceMods $entry.filename
    if ($entry.optional -and -not (Test-Path -LiteralPath $path)) { continue }
    CheckHash $path $entry.sha256
}
foreach ($file in $sourceFiles) { if (-not $known.ContainsKey($file.Name)) { throw "Mod adicional nao homologado nesta base: $($file.Name). Use uma copia da Import2 original." } }
if (-not $DownloadCache) { $DownloadCache = Join-Path $env:TEMP ('AdventurePlus-Lite-'+[guid]::NewGuid().ToString('N')) }
New-Item -ItemType Directory -Path $DownloadCache -Force | Out-Null
if ($ArachnidJar) { CheckHash $ArachnidJar $manifest.arachnid.sha256 }
else {
    $previousDownload = Join-Path ([Environment]::GetFolderPath('UserProfile')) ('Downloads\'+$manifest.arachnid.filename)
    if ((Test-Path -LiteralPath $previousDownload -PathType Leaf) -and (HashOf $previousDownload) -eq $manifest.arachnid.sha256) { $ArachnidJar = $previousDownload }
    else {
        $ArachnidJar = Join-Path $DownloadCache $manifest.arachnid.filename
        Save-LiteDownload -Url $manifest.arachnid.url -Path $ArachnidJar -Sha256 $manifest.arachnid.sha256
    }
}
foreach ($entry in $manifest.downloads) {
    $path = Join-Path $DownloadCache $entry.filename
    Save-LiteDownload -Url $entry.url -Path $path -Sha256 $entry.sha256 -Sha512 $entry.sha512
}
$fix = Join-Path $PSScriptRoot $manifest.fix.filename
CheckHash $fix $manifest.fix.sha256
Write-Host 'Criando copia independente, incluindo copias dos mundos. Aguarde...'
New-Item -ItemType Directory -Path $targetRoot | Out-Null
$targetGame = Join-Path $targetRoot 'minecraft'
# No mirror/delete flags: source is read-only and an existing destination was rejected.
& robocopy.exe $sourceGame $targetGame /E /XJ /R:1 /W:1 /NFL /NDL /NJH /NJS /NP /XD logs screenshots crash-reports .cache /XF session.lock | Out-Null
if ($LASTEXITCODE -ge 8) { throw "Falha ao copiar a instancia: robocopy $LASTEXITCODE. Origem preservada; destino incompleto nao deve ser usado." }
Copy-Item -LiteralPath (Join-Path $sourceRoot 'mmc-pack.json') -Destination $targetRoot
$cfg = Get-Content -LiteralPath (Join-Path $sourceRoot 'instance.cfg') -Raw -Encoding UTF8
$cfg = [regex]::Replace($cfg,'(?m)^name=.*$',('name=AdventurePlus-Exploracao-Lite-'+$manifest.version))
$cfg = [regex]::Replace($cfg,'(?m)^uuid=.*$','uuid='+[guid]::NewGuid().ToString('N'))
$cfg = [regex]::Replace($cfg,'(?m)^ManagedPack=.*$','ManagedPack=false')
[IO.File]::WriteAllText((Join-Path $targetRoot 'instance.cfg'),$cfg,(New-Object Text.UTF8Encoding($false)))
$backup = Join-Path $targetRoot 'antes-do-lite'
New-Item -ItemType Directory -Path $backup | Out-Null
$targetMods = Join-Path $targetGame 'mods'
foreach ($entry in $manifest.remove) {
    $path = Join-Path $targetMods $entry.filename
    if (-not (Test-Path -LiteralPath $path)) { if ($entry.optional) { continue }; throw "Ausente na copia: $($entry.filename)" }
    CheckHash $path $entry.sha256
    $resolved = (Resolve-Path -LiteralPath $path).Path
    if (-not $resolved.StartsWith($targetRoot+'\',[StringComparison]::OrdinalIgnoreCase)) { throw 'Movimento fora da copia recusado.' }
    Move-Item -LiteralPath $path -Destination (Join-Path $backup $entry.filename)
}
foreach ($entry in $manifest.downloads) { Copy-Item -LiteralPath (Join-Path $DownloadCache $entry.filename) -Destination $targetMods }
Copy-Item -LiteralPath $ArachnidJar -Destination (Join-Path $targetMods $manifest.arachnid.filename)
Copy-Item -LiteralPath $fix -Destination $targetMods
$options = Join-Path $targetGame 'options.txt'
if (Test-Path -LiteralPath $options) {
    Copy-Item -LiteralPath $options -Destination (Join-Path $backup 'options.txt')
    $text = Get-Content -LiteralPath $options -Raw -Encoding UTF8
    foreach ($property in $manifest.options.PSObject.Properties) {
        $pattern = '(?m)^'+[regex]::Escape($property.Name)+':.*$'
        if ($text -match $pattern) { $text = [regex]::Replace($text,$pattern,$property.Name+':'+$property.Value) }
        else { $text += "`n"+$property.Name+':'+$property.Value }
    }
    [IO.File]::WriteAllText($options,$text,(New-Object Text.UTF8Encoding($false)))
}
$xenon = Join-Path $targetGame 'config\xenon-options.json'
if (Test-Path -LiteralPath $xenon) {
    Copy-Item -LiteralPath $xenon -Destination (Join-Path $backup 'xenon-options.json')
    $settings = Get-Content -LiteralPath $xenon -Raw -Encoding UTF8 | ConvertFrom-Json
    $settings.quality.weather_quality='FAST'; $settings.quality.leaves_quality='FAST'
    [IO.File]::WriteAllText($xenon,($settings | ConvertTo-Json -Depth 10),(New-Object Text.UTF8Encoding($false)))
}
$arachnidConfig = Join-Path $targetGame 'config\arachnid.toml'
if (Test-Path -LiteralPath $arachnidConfig) { Copy-Item -LiteralPath $arachnidConfig -Destination (Join-Path $backup 'arachnid.toml') }
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'arachnid.toml') -Destination $arachnidConfig -Force
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'adventureplus-arachnid-fix.properties') -Destination (Join-Path $targetGame 'config\adventureplus-arachnid-fix.properties') -Force
$actual = @(Get-ChildItem -LiteralPath $targetMods -Filter '*.jar' -File)
if ($actual.Count -ne $manifest.target.Count) { throw 'Contagem de mods diferente. Nao use o destino incompleto.' }
foreach ($entry in $manifest.target) { CheckHash (Join-Path $targetMods $entry.filename) $entry.sha256 }
foreach ($file in $sourceFiles) { CheckHash $file.FullName $known[$file.Name].sha256 }
$receipt = [ordered]@{ version=$manifest.version; source=$sourceRoot; destination=$targetRoot; jarCount=$actual.Count; sourceJarsUnchanged=$true; completedUTC=[DateTime]::UtcNow.ToString('o'); publicReleaseType='prerelease'; officialArachnidHashCompared=$false }
$receipt | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $targetRoot 'lite-installation.json') -Encoding UTF8
Write-Host "PRONTO: $targetRoot" -ForegroundColor Green
Write-Host 'Abra esta NOVA instancia no Prism (Atualizar ou reabrir o launcher). A original esta preservada.'
Write-Host 'Para rollback, volte a original. Nao mova mundos com mochilas novas para uma instalacao sem elas.'
