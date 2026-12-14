@echo off
setlocal
set "MF_BOOTSTRAP=%~f0"
title Minecraft Friends - Online Edition
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; $p=[IO.File]::ReadAllText($env:MF_BOOTSTRAP); $s=$p -split '(?m)^# BEGIN POWERSHELL\r?$',2; if($s.Count -ne 2){throw 'Inicializador invalido'}; & ([scriptblock]::Create($s[1]))"
set "MF_EXIT=%ERRORLEVEL%"
if not "%MF_EXIT%"=="0" pause
exit /b %MF_EXIT%
# BEGIN POWERSHELL
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$repo = 'strteamservidores/modpack'
$root = Join-Path $env:LOCALAPPDATA 'MinecraftFriends\OnlineInstaller'
New-Item -ItemType Directory -Path $root -Force | Out-Null
$stateFile = Join-Path $root 'current.json'
$lock = $null
$stage = $null
$headers = @{'Accept'='application/vnd.github+json'; 'User-Agent'='Minecraft-Friends-Online'}
function Read-Cache {
    if (!(Test-Path -LiteralPath $stateFile -PathType Leaf)) { return }
    try {
        $s = Get-Content -LiteralPath $stateFile -Raw | ConvertFrom-Json
        if ($s.tag -notmatch '^v\d+\.\d+\.\d+$' -or $s.hash -notmatch '^[a-fA-F0-9]{64}$') { return }
        $z = Join-Path $root ($s.tag + '-' + $s.hash + '.zip')
        if ((Test-Path -LiteralPath $z -PathType Leaf) -and ((Get-FileHash -LiteralPath $z -Algorithm SHA256).Hash -eq $s.hash)) {
            return [pscustomobject]@{tag=$s.tag;hash=$s.hash;zip=$z}
        }
    } catch { Write-Warning 'Cache local invalido.' }
}
function Expand-Verified($archive,$tag,$destination) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $z = [IO.Compression.ZipFile]::OpenRead($archive)
    try {
        $seen = @{}
        $size = 0L
        foreach ($entry in $z.Entries) {
            $n = $entry.FullName.Replace('\','/')
            if ($n -match '^/|:|(^|/)\.\.?(/|$)|(^|/)[^/]*[. ](/|$)|//') { throw "Caminho ZIP invalido: $n" }
            if ($seen.ContainsKey($n)) { throw 'Entrada ZIP duplicada.' }
            $seen[$n] = $true
            $size += $entry.Length
            if ($size -gt 104857600) { throw 'Pacote do instalador excede 100 MB.' }
        }
    } finally { $z.Dispose() }
    Expand-Archive -LiteralPath $archive -DestinationPath $destination -Force
    foreach ($file in @('Minecraft-Friends.ps1','AdventurePlus-Complete.ps1','Repair-BaseFiles.ps1','mods-lock.json','base-repair-lock.json','version.json')) {
        if (!(Test-Path -LiteralPath (Join-Path $destination $file) -PathType Leaf)) { throw "Pacote incompleto: $file" }
    }
    $v = Get-Content -LiteralPath (Join-Path $destination 'version.json') -Raw | ConvertFrom-Json
    if (('v' + $v.version) -cne $tag) { throw 'Versao do pacote diverge da release.' }
}
try {
    $lock = [IO.File]::Open((Join-Path $root 'session.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
    $cached = Read-Cache
    $selected = $cached
    $stage = Join-Path $root ('run-' + [guid]::NewGuid().ToString('N'))
    Write-Host 'MINECRAFT FRIENDS | ONLINE EDITION' -ForegroundColor Green
    if ($cached) { Write-Host "Versao local: $($cached.tag)" }
    Write-Host 'Consultando GitHub Releases...'
    try {
        $release = Invoke-RestMethod -Uri "https://api.github.com/repos/$repo/releases/latest" -Headers $headers -TimeoutSec 15
        $tag = [string]$release.tag_name
        if ($release.draft -or $release.prerelease -or $tag -notmatch '^v\d+\.\d+\.\d+$') { throw 'Release estavel invalida.' }
        $assets = @($release.assets | Where-Object { $_.name -ceq 'AdventurePlus.zip' -and $_.state -eq 'uploaded' })
        if ($assets.Count -ne 1) { throw 'Release sem o pacote esperado.' }
        $asset = $assets[0]
        $url = "https://github.com/$repo/releases/download/$tag/AdventurePlus.zip"
        if ($asset.browser_download_url -cne $url -or $asset.digest -notmatch '^sha256:([a-fA-F0-9]{64})$' -or $asset.size -le 0 -or $asset.size -gt 104857600) { throw 'Metadados de integridade ausentes ou invalidos.' }
        $hash = $Matches[1].ToUpperInvariant()
        Write-Host "Versao publicada: $tag"
        if ($cached -and ([version]$tag.Substring(1) -lt [version]$cached.tag.Substring(1))) {
            Write-Warning 'Release anterior a copia local; mantendo a copia local.'
        } elseif ($cached -and $cached.tag -eq $tag -and $cached.hash -ne $hash) {
            throw 'Uma release ja instalada foi alterada. Publique uma nova versao em vez de substituir arquivos.'
        } elseif (!$cached -or $cached.tag -ne $tag) {
            $download = !$cached -or ((Read-Host 'Nova versao disponivel. Atualizar instalador? [S/n]') -notmatch '^[nN]$')
            if ($download) {
                $temp = Join-Path $root ([guid]::NewGuid().ToString('N') + '.part.zip')
                try {
                    Invoke-WebRequest -Uri $url -UseBasicParsing -OutFile $temp -TimeoutSec 120
                    if ((Get-Item -LiteralPath $temp).Length -ne $asset.size -or (Get-FileHash -LiteralPath $temp -Algorithm SHA256).Hash -ne $hash) { throw 'SHA256 ou tamanho divergente.' }
                    Expand-Verified $temp $tag $stage
                    $engine = Join-Path $stage 'Minecraft-Friends.ps1'
                    & powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File $engine -SelfTest
                    if ($LASTEXITCODE -ne 0) { throw 'Autoteste da nova versao falhou.' }
                    $zip = Join-Path $root ($tag + '-' + $hash + '.zip')
                    Move-Item -LiteralPath $temp -Destination $zip -Force
                    $next = Join-Path $root ('current-' + [guid]::NewGuid().ToString('N') + '.json')
                    @{tag=$tag;hash=$hash} | ConvertTo-Json | Set-Content -LiteralPath $next -Encoding UTF8
                    if (Test-Path -LiteralPath $stateFile) { [IO.File]::Replace($next,$stateFile,(Join-Path $root 'previous.json')) } else { [IO.File]::Move($next,$stateFile) }
                    $selected = [pscustomobject]@{tag=$tag;hash=$hash;zip=$zip}
                    Write-Host 'Atualizacao do instalador validada.' -ForegroundColor Green
                } finally { if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force } }
            }
        } else { Write-Host 'Instalador ja atualizado.' -ForegroundColor Green }
    } catch {
        Write-Warning "Atualizacao indisponivel: $($_.Exception.Message)"
        if (!$cached) { throw 'Nenhuma copia validada local. Publique a release ou verifique a internet.' }
        $selected = $cached
        Write-Host 'Usando a ultima copia validada.'
    }
    if (!$selected) { throw 'Nenhuma versao disponivel.' }
    # Always extract anew from the verified archive; never reuse modified scripts.
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    Expand-Verified $selected.zip $selected.tag $stage
    $env:MF_ONLINE_VERSION = $selected.tag
    $env:MF_ONLINE_STATE = $root
    & powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File (Join-Path $stage 'Minecraft-Friends.ps1')
    if ($LASTEXITCODE -ne 0) { throw "Instalador retornou codigo $LASTEXITCODE." }
} finally {
    if ($stage -and (Test-Path -LiteralPath $stage)) { Remove-Item -LiteralPath $stage -Recurse -Force }
    if ($lock) { $lock.Dispose() }
}
