# Minecraft Friends - Windows PowerShell 5.1
# No administrator privileges requested by this script; installers may request UAC.
param([switch]$SelfTest)
$ErrorActionPreference = 'Stop'
$Root = Join-Path $env:LOCALAPPDATA 'MinecraftFriends'
$Data = Join-Path $Root 'FreesmData'
$Cache = Join-Path $Root 'Downloads'
$PackName = 'BMC4-FORGE-1.20.1-v63-HF.zip'
$PackFile = Join-Path $Cache $PackName
$PackPage = 'https://www.curseforge.com/minecraft/modpacks/better-mc-forge-bmc4/files/9554990'
$DownloadPage = 'https://www.curseforge.com/minecraft/modpacks/better-mc-forge-bmc4/download/9554990'
$PackURL = 'https://edge.forgecdn.net/files/9554/990/BMC4-FORGE-1.20.1-v63-HF.zip'
$FreesmPage = 'https://github.com/FreesmTeam/FreesmLauncher/releases/tag/3.0.0'
$LauncherDir = Join-Path $Root 'Freesm-3.0.0'
$LauncherAsset = 'FreesmLauncher-Windows-MinGW-w64-Portable-3.0.0.zip'
$LauncherHash = '1fa2c908d9ea672b53065a4cff57e1bf105dd8b908948d16b8687737b34a9194'
$LauncherURL = 'https://github.com/FreesmTeam/FreesmLauncher/releases/download/3.0.0/' + $LauncherAsset
New-Item -ItemType Directory -Path $Root,$Data,$Cache -Force | Out-Null
function Say($Message) { Write-Host $Message -ForegroundColor Cyan }
function Read-ModLock {
    # Windows PowerShell 5.1 can emit the entire JSON array as a single pipeline object.
    # Assign the parsed value first, then enumerate each record explicitly.
    $parsed = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'mods-lock.json') -Raw | ConvertFrom-Json
    $records = @($parsed)
    if ($records.Count -ne 15) { throw "Lista de mods invalida: esperados 15 registros, encontrados $($records.Count)." }
    $seen = @{}
    foreach ($record in $records) {
        if ($record -is [array] -or $record.slug -isnot [string] -or $record.name -isnot [string] -or $record.filename -isnot [string] -or $record.filename -notmatch '^[^\\/:]+\.jar$') { throw 'Registro de mod invalido; nenhum download sera iniciado.' }
        if ($record.slug -in @('chunky','dynamic-fps')) {
            if ($record.modrinthProject -notmatch '^[A-Za-z0-9]{8}$' -or $record.modrinthVersion -notmatch '^[A-Za-z0-9]{8}$' -or $record.sha1 -notmatch '^[a-f0-9]{40}$' -or $record.forgeId -notmatch '^[a-z0-9_]+$') { throw 'Lock Performance invalido.' }
        } elseif ($record.projectID -is [array] -or $record.fileID -is [array] -or [long]$record.projectID -le 0 -or [long]$record.fileID -le 0) { throw 'Registro CurseForge invalido.' }
        if ($seen.ContainsKey($record.slug)) { throw "Slug duplicado no lock: $($record.slug)" }
        $seen[$record.slug] = $true
        Write-Output $record
    }
}
function Confirm($Message) { return ((Read-Host "$Message [S/N]") -match '^[sS]$') }
function Find-Freesm {
    if (Test-Path -LiteralPath $LauncherDir -PathType Container) {
        $exe = Get-ChildItem -LiteralPath $LauncherDir -Filter 'FreesmLauncher.exe' -File -Recurse | Select-Object -First 1
        if ($exe) { return $exe.FullName }
    }
    return $null
}
function Install-Freesm {
    if (Find-Freesm) { Say 'Freesm 3.0.0 ja localizado no perfil Minecraft Friends.'; return }
    if (-not [Environment]::Is64BitOperatingSystem -or $env:PROCESSOR_ARCHITECTURE -eq 'ARM64' -or $env:PROCESSOR_ARCHITEW6432 -eq 'ARM64') {
        throw 'Este instalador foi preparado para Windows x64 (Intel/AMD).'
    }
    if (Test-Path -LiteralPath $LauncherDir) { throw "Pasta do launcher incompleta: $LauncherDir. Renomeie-a antes de tentar novamente." }
    $archive = Join-Path $Cache $LauncherAsset
    $temp = "$archive.part"
    $stage = Join-Path $Root ('Freesm-stage-' + [guid]::NewGuid().ToString('N'))
    try {
        if (-not (Test-Path -LiteralPath $archive -PathType Leaf) -or (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash -ne $LauncherHash) {
            Say 'Baixando Freesm 3.0.0 portatil do GitHub do projeto...'
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
            $ProgressPreference = 'SilentlyContinue'
            try {
                Invoke-WebRequest -UseBasicParsing -Uri $LauncherURL -OutFile $temp -TimeoutSec 600
                if ((Get-FileHash -LiteralPath $temp -Algorithm SHA256).Hash -ne $LauncherHash) { throw 'SHA256 divergente.' }
                Move-Item -LiteralPath $temp -Destination $archive -Force
            } catch {
                Write-Warning "Download automatico falhou: $($_.Exception.Message)"
                Start-Process $FreesmPage
                Write-Host "Baixe o arquivo $LauncherAsset no GitHub do projeto."
                $manual = (Read-Host 'Cole o caminho completo do ZIP baixado').Trim().Trim('"')
                if (-not (Test-Path -LiteralPath $manual -PathType Leaf) -or (Get-FileHash -LiteralPath $manual -Algorithm SHA256).Hash -ne $LauncherHash) { throw 'ZIP ausente ou SHA256 divergente.' }
                if ($manual -ne $archive) { Copy-Item -LiteralPath $manual -Destination $archive -Force }
            }
        }
        Say 'SHA256 confirmado. Extraindo launcher...'
        Expand-Archive -LiteralPath $archive -DestinationPath $stage
        $exe = Get-ChildItem -LiteralPath $stage -Filter 'FreesmLauncher.exe' -File -Recurse | Select-Object -First 1
        if (-not $exe) { throw 'Executavel nao encontrado no ZIP.' }
        Move-Item -LiteralPath $stage -Destination $LauncherDir
        if (-not (Find-Freesm)) { throw 'Executavel nao localizado apos extracao.' }
        Say 'Freesm instalado no perfil Minecraft Friends.'
    } finally {
        if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force }
        if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    }
}
function Install-Java {
    Say 'O BMC4 precisa de Java 17. Verifique a deteccao/download de Java no Freesm.'
    Write-Host 'Na configuracao inicial, habilite Autodetect Java e Auto-download Mojang Java.'
    if (-not (Confirm 'Deseja tambem instalar o Java 17 Temurin no Windows agora?')) { return }
    if (Get-Command winget.exe -ErrorAction SilentlyContinue) {
        & winget.exe install --id EclipseAdoptium.Temurin.17.JRE --exact --source winget --accept-package-agreements --accept-source-agreements
        Write-Host "Codigo retornado pelo WinGet: $LASTEXITCODE. Confira o resultado acima."
    } else { Start-Process 'https://adoptium.net/installation/?jvmVariant=hotspot&variant=openjdk17' }
}
function Test-Pack([string]$File) {
    if (-not (Test-Path -LiteralPath $File -PathType Leaf)) { return $false }
    $zip = $null; $reader = $null
    try {
        Add-Type -AssemblyName System.IO.Compression,System.IO.Compression.FileSystem
        $zip = [System.IO.Compression.ZipFile]::OpenRead($File)
        $entry = $zip.GetEntry('manifest.json')
        if (-not $entry) { return $false }
        $reader = New-Object System.IO.StreamReader($entry.Open())
        $manifest = $reader.ReadToEnd() | ConvertFrom-Json
        $loader = @($manifest.minecraft.modLoaders | Where-Object { $_.id -like 'forge-*' })
        return ($manifest.minecraft.version -eq '1.20.1' -and $loader.Count -gt 0 -and $manifest.name -match 'Better\s*MC|BMC4' -and @($manifest.files).Count -gt 0)
    } catch { return $false } finally { if ($reader) { $reader.Dispose() }; if ($zip) { $zip.Dispose() } }
}
function Get-Pack {
    if (Test-Pack $PackFile) { Say 'ZIP do modpack ja existe no cache.'; return }
    $tmp = "$PackFile.part"
    try {
        Say 'Baixando Better MC BMC4 v63 HF do CDN do CurseForge...'
        $ProgressPreference = 'SilentlyContinue'
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -UseBasicParsing -Uri $PackURL -OutFile $tmp -TimeoutSec 600
        if (-not (Test-Pack $tmp)) { throw 'ZIP ou manifesto invalido.' }
        Move-Item -LiteralPath $tmp -Destination $PackFile -Force
    } catch {
        Write-Warning 'Download automatico indisponivel. Use o download oficial no navegador.'
        Start-Process $DownloadPage
        Write-Host "Arquivo esperado: $PackName"
        Write-Host 'Aguarde o download e cole o caminho completo do ZIP abaixo.'
        $manual = (Read-Host 'Caminho do ZIP').Trim().Trim('"')
        if (-not $manual -or [IO.Path]::GetFileName($manual) -ne $PackName -or -not (Test-Pack $manual)) { throw 'Arquivo incorreto. Use a versao v63 HF do link oficial.' }
        if ($manual -ne $PackFile) { Copy-Item -LiteralPath $manual -Destination $PackFile -Force }
    } finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force } }
    Say 'Manifesto do modpack validado (Minecraft 1.20.1 / Forge).'
}
function Open-Freesm([string[]]$Extra = @()) {
    $p = Find-Freesm
    if (-not $p) { throw 'Instale o Freesm primeiro (opcao 2).' }
    $arguments = @('--dir', ('"' + $Data + '"')) + $Extra
    Start-Process -FilePath $p -WorkingDirectory (Split-Path -Parent $p) -ArgumentList $arguments
}
function New-FriendsShortcut {
    try {
        $exe=Find-Freesm
        if(-not $exe){return}
        $desktop=[Environment]::GetFolderPath('DesktopDirectory')
        if(-not (Test-Path -LiteralPath $desktop)){return}
        $shell=New-Object -ComObject WScript.Shell
        $shortcut=$shell.CreateShortcut((Join-Path $desktop 'Minecraft Friends.lnk'))
        $shortcut.TargetPath=$exe
        $shortcut.Arguments='--dir "'+$Data+'"'
        $shortcut.WorkingDirectory=Split-Path -Parent $exe
        $shortcut.Save()
        Say 'Atalho Minecraft Friends criado na area de trabalho.'
    } catch { Write-Warning ('Nao foi possivel criar atalho: '+$_.Exception.Message) }
}
function Get-Instances {
    $dir = Join-Path $Data 'instances'
    if (Test-Path -LiteralPath $dir) {
        Get-ChildItem -LiteralPath $dir -Directory | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'instance.cfg') }
    }
}

# Build an importable CurseForge manifest locally, leaving the base archive intact.
function Build-AdventurePack {
    Get-Pack
    Add-Type -AssemblyName System.IO.Compression,System.IO.Compression.FileSystem
    $lock = @(Read-ModLock)
    $variant = 'Core'
    $dest = Join-Path $Cache ("Minecraft-Friends-AdventurePlus-v1.8-$variant.zip")
    $tmp = "$dest.part"
    $report = New-Object 'System.Collections.Generic.List[object]'
    $archive = $null; $reader = $null; $writer = $null
    try {
        Copy-Item -LiteralPath $PackFile -Destination $tmp -Force
        $archive = [System.IO.Compression.ZipFile]::Open($tmp, [System.IO.Compression.ZipArchiveMode]::Update)
        $entry = $archive.GetEntry('manifest.json')
        if (-not $entry) { throw 'Manifesto original ausente.' }
        $reader = New-Object System.IO.StreamReader($entry.Open())
        $manifest = $reader.ReadToEnd() | ConvertFrom-Json
        $reader.Dispose(); $reader = $null
        $files = New-Object 'System.Collections.Generic.List[object]'
        $seen = @{}
        foreach ($item in @($manifest.files)) {
            $key = [string]$item.projectID
            if ($seen.ContainsKey($key)) {
                if ([int]$seen[$key].fileID -ne [int]$item.fileID) { throw "Conflito de versoes no manifesto original: projeto $key" }
                if ($item.required) { $seen[$key].required = $true }
                continue
            }
            $seen[$key] = $item
            $files.Add($item)
        }
        foreach ($mod in $lock) {
            # Pinned Modrinth extras are fetched after import.
            if ($mod.slug -in @('create-repair','world-host','chunky','dynamic-fps')) { continue }
            $key = [string]$mod.projectID
            $status = 'ADICIONADO'
            if ($seen.ContainsKey($key)) {
                $actual = $seen[$key]
                $actual.required = $true
                $status = 'PRESERVADO DO BMC4'
            } else {
                # A mod embedded directly in overrides cannot be identified by projectID.
                # Stop for a known filename rather than risk a second copy.
                $prefix = switch ($mod.slug) {
                    'playeranimator' { 'player-animation-lib' }
                    'irons-spells-n-spellbooks' { 'irons_spellbooks' }
                    'irons-lib' { 'irons_lib' }
                    'simple-voice-chat' { 'voicechat' }
                    default { $mod.slug }
                }
                $overrideRoot = ([string]$manifest.overrides).TrimEnd('/') + '/mods/'
                $pattern = '^' + [regex]::Escape($prefix) + '[-_.]'
                $embedded = @($archive.Entries | Where-Object { $_.FullName.StartsWith($overrideRoot,[StringComparison]::OrdinalIgnoreCase) -and $_.Name -like '*.jar' -and $_.Name -match $pattern })
                if ($embedded.Count -gt 0) { throw "Possivel duplicidade em overrides: $($mod.name). Confira o ZIP original antes de prosseguir." }
                $actual = [pscustomobject]@{ projectID=[int]$mod.projectID; fileID=[int]$mod.fileID; required=$true }
                $seen[$key] = $actual
                $files.Add($actual)
            }
            $report.Add([pscustomobject]@{name=$mod.name; projectID=$actual.projectID; fileID=$actual.fileID; status=$status})
            Say ("{0}: {1} (arquivo {2})" -f $mod.name,$status,$actual.fileID)
        }
        # Explicitly select all original optional entries to prevent the optional-mod dialog.
        foreach($file in $files){$file.required=$true}
        $manifest.files = @($files.ToArray())
        $manifest.name = "Minecraft Friends Adventure+ 1.8 ($variant)"
        $manifest.version = "1.8-BMC4-v63HF-$variant"
        $entry.Delete()
        $entry = $archive.CreateEntry('manifest.json')
        $writer = New-Object System.IO.StreamWriter($entry.Open(), (New-Object System.Text.UTF8Encoding($false)))
        $writer.Write(($manifest | ConvertTo-Json -Depth 30))
        $writer.Dispose(); $writer = $null
        $archive.Dispose(); $archive = $null
        # Reopen and validate generated archive and ID uniqueness.
        $archive = [System.IO.Compression.ZipFile]::OpenRead($tmp)
        $reader = New-Object System.IO.StreamReader($archive.GetEntry('manifest.json').Open())
        $check = $reader.ReadToEnd() | ConvertFrom-Json
        if ($check.minecraft.version -ne '1.20.1' -or -not @($check.minecraft.modLoaders | Where-Object { $_.id -like 'forge-*' }).Count) { throw 'Versao/loader invalido.' }
        if (@($check.files | Group-Object projectID | Where-Object Count -gt 1).Count) { throw 'Projetos duplicados no resultado.' }
        foreach ($r in $report) { if (-not @($check.files | Where-Object { $_.projectID -eq $r.projectID -and $_.fileID -eq $r.fileID }).Count) { throw "Mod ausente: $($r.name)" } }
        $reader.Dispose(); $reader = $null; $archive.Dispose(); $archive = $null
        Move-Item -LiteralPath $tmp -Destination $dest -Force
        $report.ToArray() | Export-Csv -LiteralPath (Join-Path $Cache "AdventurePlus-$variant-relatorio.csv") -NoTypeInformation -Encoding UTF8
        $sha = (Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash
        Say "Pacote construido: $dest"
        Say "SHA256 local: $sha"
        return $dest
    } finally {
        if ($writer) { $writer.Dispose() }; if ($reader) { $reader.Dispose() }; if ($archive) { $archive.Dispose() }
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force }
    }
}
function Audit-Adventure {
    $items = @(Get-Instances)
    if (-not $items.Count) { Say 'Nenhuma instancia encontrada.'; return }
    for ($i=0; $i -lt $items.Count; $i++) { Write-Host ('[{0}] {1}' -f ($i+1),$items[$i].Name) }
    $choice=0
    if (-not [int]::TryParse((Read-Host 'Selecione a instancia (0 cancela)'),[ref]$choice) -or $choice -lt 1 -or $choice -gt $items.Count) { return }
    $item=$items[$choice-1]
    $folder=$null
    foreach ($sub in @('.minecraft\mods','minecraft\mods')) { $p=Join-Path $item.FullName $sub; if (Test-Path -LiteralPath $p -PathType Container) { $folder=$p; break } }
    if (-not $folder) { throw 'Pasta mods nao encontrada.' }
    Add-Type -AssemblyName System.IO.Compression,System.IO.Compression.FileSystem
    $ids=@{}; $bad=@(); $jars=@(Get-ChildItem -LiteralPath $folder -File -Filter '*.jar')
    foreach ($jar in $jars) {
        $z=$null; $r=$null
        try {
            $z=[IO.Compression.ZipFile]::OpenRead($jar.FullName)
            $e=$z.GetEntry('META-INF/mods.toml')
            if ($e) {
                $r=New-Object IO.StreamReader($e.Open()); $toml=$r.ReadToEnd()
                foreach ($block in [regex]::Matches($toml,'(?ms)^\s*\[\[mods\]\]\s*\r?\n(.*?)(?=^\s*\[|\z)')) {
                    $id=[regex]::Match($block.Groups[1].Value,'(?m)^\s*modId\s*=\s*["'']([^"'']+)["'']')
                    if ($id.Success) { $k=$id.Groups[1].Value; if (-not $ids.ContainsKey($k)) { $ids[$k]=@() }; $ids[$k]+=$jar.Name }
                }
            }
        } catch { $bad+=$jar.Name } finally { if($r){$r.Dispose()}; if($z){$z.Dispose()} }
    }
    $dupes=@($ids.Keys | Where-Object { @($ids[$_] | Select-Object -Unique).Count -gt 1 })
    foreach($k in $dupes){ Write-Warning ("ID duplicado: $k => " + ($ids[$k] -join ', ')) }
    foreach($b in $bad){ Write-Warning "JAR ilegivel: $b" }
    $lock = @(Read-ModLock)
    foreach($m in $lock){
        $found=@($jars | Where-Object Name -eq $m.filename)
        if($found.Count){ Say "Versao prevista encontrada: $($m.name)" } elseif($m.role -ne 'optional'){ Write-Warning "Nome/versao prevista nao localizada: $($m.name). Pode estar em outra versao preservada ou faltar." }
    }
    $inventory=Join-Path $Cache ('inventario-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff') + '.csv')
    $jars | ForEach-Object { [pscustomobject]@{File=$_.Name; SHA256=(Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash} } | Export-Csv -LiteralPath $inventory -NoTypeInformation -Encoding UTF8
    Say "JARs: $($jars.Count); IDs Forge duplicados detectados: $($dupes.Count); ilegivel: $($bad.Count)."
    Say "Inventario: $inventory"
    Write-Host 'Auditoria parcial: nao analisa JARs internos, intervalos de versao, mixins ou conflitos de execucao. Nao altera arquivos.'
}

# Freesm 3.0.0 classifies any ZIP with a nested /shaders/ path as a shader pack.
# Keep the full original archive, remove only these entries from a temporary
# import copy, then restore the original overrides after the new instance exists.
function New-ImportArchive([string]$FullPack) {
    Add-Type -AssemblyName System.IO.Compression,System.IO.Compression.FileSystem
    $safe = Join-Path $Cache ([IO.Path]::GetFileNameWithoutExtension($FullPack) + '-Import.zip')
    $tmp = "$safe.part"
    $z=$null; $r=$null
    try {
        Copy-Item -LiteralPath $FullPack -Destination $tmp -Force
        $z=[IO.Compression.ZipFile]::Open($tmp,[IO.Compression.ZipArchiveMode]::Update)
        $r=New-Object IO.StreamReader($z.GetEntry('manifest.json').Open())
        $m=$r.ReadToEnd() | ConvertFrom-Json; $r.Dispose(); $r=$null
        $prefix=([string]$m.overrides).TrimEnd('/') + '/'
        $matches=@($z.Entries | Where-Object { ($_.FullName -replace '\\','/') -match '(^|/)shaders(/|$)' })
        foreach($e in $matches) {
            if (-not $e.FullName.StartsWith($prefix,[StringComparison]::Ordinal)) { throw "Caminho de shader inesperado fora dos overrides: $($e.FullName)" }
        }
        foreach($e in $matches){ $e.Delete() }
        $z.Dispose(); $z=$null
        $z=[IO.Compression.ZipFile]::OpenRead($tmp)
        if (-not $z.GetEntry('manifest.json') -or @($z.Entries | Where-Object { ($_.FullName -replace '\\','/') -match '(^|/)shaders(/|$)' }).Count) { throw 'ZIP de importacao invalido.' }
        $z.Dispose(); $z=$null
        Move-Item -LiteralPath $tmp -Destination $safe -Force
        Say "Importacao: $($matches.Count) entradas de shaders separadas; manifesto e demais arquivos mantidos."
        return $safe
    } finally { if($r){$r.Dispose()}; if($z){$z.Dispose()}; if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp -Force} }
}
function Restore-ShaderOverrides([string]$FullPack,[string]$Game) {
    Add-Type -AssemblyName System.IO.Compression,System.IO.Compression.FileSystem
    $z=[IO.Compression.ZipFile]::OpenRead($FullPack); $r=$null
    $restored=0
    try {
        $r=New-Object IO.StreamReader($z.GetEntry('manifest.json').Open())
        $m=$r.ReadToEnd() | ConvertFrom-Json; $r.Dispose(); $r=$null
        $prefix=([string]$m.overrides).TrimEnd('/') + '/'
        $rootPath=[IO.Path]::GetFullPath($Game).TrimEnd('\') + '\'
        foreach($e in $z.Entries) {
            if (-not $e.FullName.StartsWith($prefix,[StringComparison]::Ordinal) -or $e.FullName -notmatch '(^|/)shaders(/|$)' -or -not $e.Name) { continue }
            $rel=$e.FullName.Substring($prefix.Length)
            if ($rel -match '[\\:*?"<>|]' -or $rel -match '(^|/)\.\.?(/|$)') { throw "Caminho inseguro no ZIP: $rel" }
            $dest=[IO.Path]::GetFullPath((Join-Path $Game ($rel -replace '/','\')))
            if (-not $dest.StartsWith($rootPath,[StringComparison]::OrdinalIgnoreCase)) { throw 'Caminho fora da instancia.' }
            $parent=Split-Path -Parent $dest
            New-Item -ItemType Directory -Path $parent -Force | Out-Null
            if (Test-Path -LiteralPath $dest) {
                # Do not overwrite an existing local customization.
                Write-Warning "Arquivo ja existente, preservado: $rel"; continue
            }
            [IO.Compression.ZipFileExtensions]::ExtractToFile($e,$dest,$false)
            $restored++
        }
    } finally { if($r){$r.Dispose()}; $z.Dispose() }
    Say "Arquivos originais restaurados: $restored."
}
function Get-AdventureGame($Item) {
    $pack=Join-Path $Item.FullName 'mmc-pack.json'
    $cfg=Join-Path $Item.FullName 'instance.cfg'
    try {
        if ((Get-Content -LiteralPath $cfg -Raw) -notmatch '(?im)^name\s*=.*Adventure') { return }
        $c=(Get-Content -LiteralPath $pack -Raw | ConvertFrom-Json).components
        if (-not @($c | Where-Object { $_.uid -eq 'net.minecraft' -and $_.version -eq '1.20.1' }).Count -or -not @($c | Where-Object { $_.uid -eq 'net.minecraftforge' }).Count) { return }
        foreach($sub in @('.minecraft','minecraft')) {
            $game=Join-Path $Item.FullName $sub
            $mods=Join-Path $game 'mods'
            if ((Test-Path -LiteralPath $mods -PathType Container) -and @(Get-ChildItem -LiteralPath $mods -File -Filter '*.jar').Count -gt 0) { return $game }
        }
    } catch { return }
}
function Import-Pack([switch]$Repair) {
    Install-Freesm
    $before=@(Get-Instances)
    $variant='Core'
    $receipt=Join-Path $Cache "AdventurePlus-v1.8-$variant-instancia.txt"
    if (-not $Repair -and (Test-Path -LiteralPath $receipt)) {
        $previous=(Get-Content -LiteralPath $receipt -Raw).Trim()
        foreach($i in $before) {
            if($i.FullName -eq $previous -and (Get-AdventureGame $i)) { Say 'Instancia v1.8 ja localizada; nenhum download repetido. Use opcao 5 para uma nova copia.'; Open-Freesm; return }
        }
    }
    $adventure=Build-AdventurePack
    $safe=New-ImportArchive $adventure
    $oldPaths=@($before | ForEach-Object { $_.FullName })
    Say 'Abrindo o Freesm para importar Adventure+ v1.8.'
    Write-Host 'Confirme a janela de criacao da instancia (se aparecer). Nao selecione a instancia vanilla.'
    Write-Host 'No primeiro uso, finalize o assistente do launcher e use uma conta com licenca valida.'
    Write-Host 'O BAT acompanha a criacao. Downloads bloqueados pelos autores podem exigir acao manual.'
    Open-Freesm -Extra @('--import', ('"' + $safe + '"'))
    $deadline=(Get-Date).AddMinutes(30)
    do {
        foreach($i in @(Get-Instances)) {
            if($oldPaths -contains $i.FullName){continue}
            $game=Get-AdventureGame $i
            if(-not $game){continue}
            $countBefore=@(Get-ChildItem -LiteralPath (Join-Path $game 'mods') -Filter '*.jar' -File).Count
            Start-Sleep -Seconds 10
            if(-not (Get-AdventureGame $i) -or @(Get-ChildItem -LiteralPath (Join-Path $game 'mods') -Filter '*.jar' -File).Count -ne $countBefore){continue}
            Restore-ShaderOverrides $adventure $game
            $mods=Join-Path $game 'mods'
            $jars=@(Get-ChildItem -LiteralPath $mods -File -Filter '*.jar')
            # Verify exact files for additions; base projects can retain other versions.
            $lock = @(Read-ModLock)
            $report=@(Import-Csv -LiteralPath (Join-Path $Cache "AdventurePlus-$variant-relatorio.csv"))
            $missing=@(foreach($m in $lock){if(@($report | Where-Object { $_.projectID -eq $m.projectID -and $_.status -eq 'ADICIONADO' }).Count -and -not @($jars | Where-Object Name -eq $m.filename).Count){$m.name}})
            Say "Instancia Forge 1.20.1 localizada: $($i.Name). JARs: $($jars.Count)."
            if($missing.Count){Write-Warning ('Arquivos adicionais ainda nao encontrados: '+($missing -join ', ')+'. A opcao 1 ou 12 confere os arquivos localmente.')}
            Set-Content -LiteralPath $receipt -Value $i.FullName -Encoding UTF8
            Say 'Importacao detectada. Execute a opcao 1 para concluir mods extras e shaders.'
            return
        }
        Start-Sleep -Seconds 5
    } while((Get-Date) -lt $deadline)
    throw "Importacao nao confirmada. Confira a janela do launcher e seus logs. ZIP completo preservado: $adventure. ZIP para importacao: $safe"
}
function Memory-Guide {
    $gib = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB, 1)
    $ram = if ($gib -lt 10) { 4096 } elseif ($gib -lt 14) { 5120 } elseif ($gib -lt 24) { 6144 } else { 8192 }
    Say "RAM detectada: $gib GB. Ponto de partida: $ram MB de memoria maxima."
    if ($gib -lt 10) { Write-Warning 'Este PC pode nao ter RAM suficiente para o BMC4. Feche outros programas.' }
    Write-Host 'Freesm > clique direito no Better MC > Editar > Configuracoes > Java.'
    Write-Host "Ative a configuracao de memoria da instancia. Minima: 1024 MB; maxima: $ram MB."
    Write-Host 'Comece sem shaders e com distancia de renderizacao de 8 a 10 chunks.'
    Open-Freesm
}
function Play {
    $items = @(Get-Instances)
    if ($items.Count -eq 0) { Say 'Nenhuma instancia encontrada. Importe o modpack primeiro.'; Open-Freesm; return }
    for ($i=0; $i -lt $items.Count; $i++) { Write-Host ('[{0}] {1}' -f ($i+1),$items[$i].Name) }
    $choice = 0
    $valid = [int]::TryParse((Read-Host 'Escolha a instancia (0 abre o Freesm)'), [ref]$choice)
    if ($valid -and $choice -ge 1 -and $choice -le $items.Count) {
        Open-Freesm -Extra @('--launch', ('"' + $items[$choice-1].Name + '"'))
    } else { Open-Freesm }
}
function Backup-Worlds {
    $items = @(Get-Instances)
    if ($items.Count -eq 0) { Say 'Nenhuma instancia encontrada.'; return }
    Write-Host 'Feche o Minecraft antes do backup para evitar mundos inconsistentes.'
    if (-not (Confirm 'O jogo esta fechado e deseja copiar os mundos?')) { return }
    $dest = Join-Path (Join-Path $Root 'Backups') (Get-Date -Format 'yyyyMMdd-HHmmss-fff')
    foreach ($item in $items) {
        foreach ($sub in @('.minecraft\saves','minecraft\saves')) {
            $src = Join-Path $item.FullName $sub
            if (Test-Path -LiteralPath $src -PathType Container) {
                $target = Join-Path (Join-Path $dest $item.Name) $sub
                New-Item -ItemType Directory -Path $target -Force | Out-Null
                Get-ChildItem -LiteralPath $src -Force | Copy-Item -Destination $target -Recurse -Force
            }
        }
    }
    if (Test-Path -LiteralPath $dest) { Say "Backup salvo: $dest" } else { Say 'Nenhum mundo local encontrado.' }
}
function Update-Guide {
    Say 'Versao do grupo: BMC4 v63 HF. Nao atualize mods individualmente.'
    Write-Host 'Para trocar a versao, combine com todos, inclusive o servidor, e faca backup antes.'
    Start-Process 'https://www.curseforge.com/minecraft/modpacks/better-mc-forge-bmc4/files/all'
}
function Install-Shaders([string]$TargetGame,[switch]$All) {
    $game=$TargetGame
    if(-not $game){
    $items = @(Get-Instances | Where-Object {
        $pack = Join-Path $_.FullName 'mmc-pack.json'
        if (Test-Path -LiteralPath $pack) {
            try {
                $components = (Get-Content -LiteralPath $pack -Raw | ConvertFrom-Json).components
                (@($components | Where-Object { $_.uid -eq 'net.minecraft' -and $_.version -eq '1.20.1' }).Count -gt 0) -and
                (@($components | Where-Object { $_.uid -eq 'net.minecraftforge' }).Count -gt 0)
            } catch { $false }
        } else { $false }
    })
    if ($items.Count -eq 0) { Say 'Importe e conclua a instalacao do Better MC no Freesm primeiro.'; return }
    for ($i=0; $i -lt $items.Count; $i++) { Write-Host ('[{0}] {1}' -f ($i+1),$items[$i].Name) }
    $choice = 0
    if (-not [int]::TryParse((Read-Host 'Selecione a instancia Better MC (0 cancela)'), [ref]$choice) -or $choice -lt 1 -or $choice -gt $items.Count) { return }
    $instance = $items[$choice-1].FullName
    $game = $null
    foreach ($sub in @('.minecraft','minecraft')) {
        $candidate = Join-Path $instance $sub
        if (Test-Path -LiteralPath (Join-Path $candidate 'mods') -PathType Container) { $game = $candidate; break }
    }
    if (-not $game) { throw 'Pasta mods nao encontrada. Conclua a importacao no Freesm e tente novamente.' }
    if (-not (Confirm 'O Minecraft esta fechado e a instancia escolhida e a correta?')) { return }
    }
    if(@(Get-Process -Name java,javaw -ErrorAction SilentlyContinue).Count){throw 'Feche o Minecraft e outros processos Java antes de instalar shaders.'}
    $folder = Join-Path $game 'shaderpacks'
    New-Item -ItemType Directory -Path $folder -Force | Out-Null
    $shaders = @(
        @{ Name='Baixo - MakeUp Ultra Fast'; Slug='makeup-ultra-fast-shaders'; Id='vXV151ey'; Profile='Low ou perfil leve' },
        @{ Name='Medio - Complementary Reimagined'; Slug='complementary-reimagined'; Id='vxxxESqv'; Profile='Medium' },
        @{ Name='Alto - Complementary Unbound'; Slug='complementary-unbound'; Id='B1kyfoUZ'; Profile='High ou Ultra' }
    )
    if($All){$pick='4'}else{
        Write-Host '[1] Baixo  [2] Medio  [3] Alto  [4] Todos  [0] Cancelar'
        $pick = Read-Host 'Quais shaders deseja baixar?'
    }
    $selected = switch ($pick) { '1' { $shaders[0] }; '2' { $shaders[1] }; '3' { $shaders[2] }; '4' { $shaders }; default { } }
    if (-not $selected) { return }
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $ProgressPreference = 'SilentlyContinue'
    $shaderFailures=@()
    foreach ($shader in $selected) {
        $tmp = $null
        try {
            Say "Consultando Modrinth: $($shader.Name)"
            $v = Invoke-RestMethod -Uri ('https://api.modrinth.com/v2/version/' + $shader.Id) -UserAgent 'MinecraftFriends-Setup/1.8 (personal Windows installer)' -TimeoutSec 60
            $project = Invoke-RestMethod -Uri ('https://api.modrinth.com/v2/project/' + $shader.Slug) -UserAgent 'MinecraftFriends-Setup/1.8 (personal Windows installer)' -TimeoutSec 60
            if ($v.project_id -ne $project.id -or $v.game_versions -notcontains '1.20.1') { throw 'Versao nao confirmada para Minecraft 1.20.1.' }
            $f = @($v.files | Where-Object { $_.primary -and $_.filename -like '*.zip' } | Select-Object -First 1)
            if ($f.Count -eq 0) { throw 'ZIP principal nao encontrado.' }
            $f = $f[0]
            $uri = [uri]$f.url
            if ($uri.Scheme -ne 'https' -or $uri.Host -ne 'cdn.modrinth.com' -or $f.hashes.sha512 -notmatch '^[a-fA-F0-9]{128}$' -or $f.filename -ne [IO.Path]::GetFileName($f.filename) -or $f.filename -match '[\\/:*?"<>|]') { throw 'Dados de download invalidos.' }
            $dest = Join-Path $folder $f.filename
            if (Test-Path -LiteralPath $dest) {
                if ((Get-FileHash -LiteralPath $dest -Algorithm SHA512).Hash -eq $f.hashes.sha512) { Say "Ja instalado: $($f.filename)"; continue }
                if (-not (Confirm "Arquivo existente diferente: $($f.filename). Substituir?")) { throw 'Arquivo divergente preservado.' }
            }
            $tmp = Join-Path $folder ('.download-' + [guid]::NewGuid().ToString('N') + '.part')
            Invoke-WebRequest -UseBasicParsing -Uri $uri.AbsoluteUri -OutFile $tmp -TimeoutSec 180
            if ((Get-FileHash -LiteralPath $tmp -Algorithm SHA512).Hash -ne $f.hashes.sha512) { throw 'SHA512 divergente; download descartado.' }
            Add-Type -AssemblyName System.IO.Compression,System.IO.Compression.FileSystem
            $archive = [IO.Compression.ZipFile]::OpenRead($tmp)
            try { if (-not @($archive.Entries | Where-Object { $_.FullName -like 'shaders/*' }).Count) { throw 'ZIP nao contem pasta shaders.' } } finally { $archive.Dispose() }
            Move-Item -LiteralPath $tmp -Destination $dest -Force
            Say "Instalado: $($f.filename) | Perfil sugerido: $($shader.Profile)"
        } catch {
            $shaderFailures+=$shader.Name
            Write-Warning "$($shader.Name): $($_.Exception.Message)"
            Write-Host ('Download manual: https://modrinth.com/shader/' + $shader.Slug + '/version/' + $shader.Id)
        } finally { if ($tmp -and (Test-Path -LiteralPath $tmp)) { Remove-Item -LiteralPath $tmp -Force } }
    }
    Write-Host "Pasta dos shaders: $folder"
    Write-Host 'No jogo: Opcoes > Configuracoes de video > Shader Packs. Escolha o ZIP e o perfil de qualidade.'
    Write-Host 'Se o menu nao existir, confira o carregador de shaders original do BMC4; nao instale OptiFine por cima.'
    Write-Host 'Os shaders nao sao ativados automaticamente e nao precisam ser instalados no servidor.'
    if($shaderFailures.Count){throw ('Shaders pendentes: '+($shaderFailures -join ', '))}
    Say 'Todos os shaders selecionados foram verificados.'
}

. (Join-Path $PSScriptRoot 'AdventurePlus-Complete.ps1')
. (Join-Path $PSScriptRoot 'Repair-BaseFiles.ps1')

if ($SelfTest) {
    $stabilityScript=Join-Path $PSScriptRoot 'stability\Sync-Stability.ps1'
    if(!(Test-Path -LiteralPath $stabilityScript -PathType Leaf)){throw 'Payload Stability ausente; publicacao bloqueada.'}
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $stabilityScript -SelfTest
    if($LASTEXITCODE -ne 0){throw 'Autoteste Stability falhou.'}
    Test-BaseRepairPaths
    $baseRows=@(Read-BaseRepairLock)
    if($baseRows.Count -ne 8){throw 'Falha: lock de recuperacao BMC4.'}
    $items = @(Read-ModLock)
    if ($items.Count -ne 15) { throw 'Falha: quantidade de registros.' }
    $worldHost = @($items | Where-Object slug -eq 'world-host')
    if($worldHost.Count -ne 1 -or $worldHost[0].filename -ne 'world-host-0.5.2+1.20.1-forge.jar'){throw 'Falha: lock World Host.'}
    $luna = [pscustomobject]@{Name='luna_minecraft-forge-5.3.1.jar';Ids=@('luna')}
    $netherite = [pscustomobject]@{Name='netherite_tweaks_luna-1.2.3-forge-1.20.1.jar';Ids=@('netherite_tweaks_luna')}
    $wh = [pscustomobject]@{Name='world-host-0.5.2+1.20.1-forge.jar';Ids=@('world_host')}
    if(-not (Test-RetiredMultiplayer $luna) -or (Test-RetiredMultiplayer $netherite) -or (Test-RetiredMultiplayer $wh)){throw 'Falha: selecao de mods multiplayer.'}
    foreach($name in @('Essential-forge.jar','e4all-forge-2.2.0.jar','e4mc-forge.jar')){
        if(-not (Test-RetiredMultiplayer ([pscustomobject]@{Name=$name;Ids=@()}))){throw 'Falha: selecao de multiplayer anterior.'}
    }
    if(@(Get-ModMatches $worldHost[0] @($luna,$netherite,$wh)).Count -ne 1){throw 'Falha: identificacao World Host.'}
    Say 'AUTOTESTE MULTIPLAYER OK: World Host, Luna e preservacao Netherite Tweaks.'
    $p = @($items | Where-Object slug -eq 'chunky')
    if($p.Count -ne 1 -or $p[0].filename -ne 'Chunky-1.3.146.jar' -or $p[0].modrinthProject -ne 'fALzjamp' -or $p[0].modrinthVersion -ne '4FTDk9wv' -or $p[0].sha1 -ne '0b782d12b4ac3b03a94c28f32e9b2d5587d1dd50' -or $p[0].forgeId -ne 'chunky'){throw 'Falha: lock Chunky.'}
    $fakePerf = [pscustomobject]@{Name=$p[0].filename;Ids=@('chunky')}
    if(@(Get-ModMatches $p[0] @($fakePerf)).Count -ne 1){throw 'Falha: identificacao Chunky.'}
    $p = @($items | Where-Object slug -eq 'dynamic-fps')
    if($p.Count -ne 1 -or $p[0].filename -ne 'dynamic-fps-3.9.5+minecraft-1.20.0-forge.jar' -or $p[0].modrinthProject -ne 'LQ3K71Q1' -or $p[0].modrinthVersion -ne 'JsDP4XZK' -or $p[0].sha1 -ne 'a034d1752abd84dc188852dac1ef87fb8ab2247a' -or $p[0].forgeId -ne 'dynamic_fps'){throw 'Falha: lock Dynamic FPS.'}
    $fakePerf = [pscustomobject]@{Name=$p[0].filename;Ids=@('dynamic_fps')}
    if(@(Get-ModMatches $p[0] @($fakePerf)).Count -ne 1){throw 'Falha: identificacao Dynamic FPS.'}
    Say 'AUTOTESTE PERFORMANCE OK: Chunky e Dynamic FPS.'
    $create = @($items | Where-Object slug -eq 'create')[0]
    $fake = @(
        [pscustomobject]@{Name='create-1.20.1-6.0.8.jar';Ids=@('create')},
        [pscustomobject]@{Name='create-1.20.1-addon.jar';Ids=@('create_addon')}
    )
    $matches = @(Get-ModMatches $create $fake)
    if ($matches.Count -ne 1 -or $matches[0].Ids[0] -ne 'create') { throw 'Falha: identificacao de Create.' }
    $fake += [pscustomobject]@{Name='create-duplicate.jar';Ids=@('create')}
    if (@(Get-ModMatches $create $fake).Count -ne 2) { throw 'Falha: deteccao de duplicidade.' }
    # Regression: Forge permits inline comments after TOML table headers.
    Add-Type -AssemblyName System.IO.Compression,System.IO.Compression.FileSystem
    $testJar=Join-Path ([IO.Path]::GetTempPath()) ('mcf-toml-'+[guid]::NewGuid().ToString('N')+'.jar')
    try {
        $testZip=[IO.Compression.ZipFile]::Open($testJar,[IO.Compression.ZipArchiveMode]::Create)
        try {
            $entry=$testZip.CreateEntry('META-INF/mods.toml')
            $writer=New-Object IO.StreamWriter($entry.Open())
            try {
                $writer.Write(@'
modLoader="javafml"
[[mods]] #mandatory
modId="irons_spellbooks" #mandatory
version="3.16.4"
[[dependencies.irons_spellbooks]] #optional
modId="forge" #mandatory
mandatory=true #mandatory
[[dependencies.irons_spellbooks]]
modId="curios"
mandatory=true
[[dependencies.irons_spellbooks]] #optional
modId="optional_library"
mandatory=false
'@)
            } finally {$writer.Dispose()}
        } finally {$testZip.Dispose()}
        $info=Get-ForgeJarInfo $testJar
        if($info.Ids.Count -ne 1 -or $info.Ids[0] -ne 'irons_spellbooks'){throw 'Falha: leitura TOML com comentario inline.'}
        if($info.Required.Count -ne 2 -or $info.Required -notcontains 'forge' -or $info.Required -notcontains 'curios'){throw 'Falha: leitura de dependencias TOML.'}
        Say 'AUTOTESTE TOML OK: ID Forge e dependencias com comentarios inline.'
    } finally {if(Test-Path -LiteralPath $testJar){Remove-Item -LiteralPath $testJar -Force}}
    foreach($item in $items){if($item.modrinthVersion){Write-Host "$($item.name) | $($item.modrinthVersion)"}else{Write-Host "$($item.name) | $($item.fileID)"}}
    Say 'AUTOTESTE OK: 15 registros individuais; correspondencia exata e duplicidade conferidas.'
    exit 0
}

do {
    Clear-Host
    Write-Host '=============================================' -ForegroundColor DarkGreen
    if ($env:MF_ONLINE_VERSION) {
        Write-Host ('   MINECRAFT FRIENDS | ONLINE ' + $env:MF_ONLINE_VERSION) -ForegroundColor Green
        Write-Host '   Base BMC4 v63 HF | World Host em homologacao | Use opcao 1.'
    } else { Write-Host '   MINECRAFT FRIENDS | ADVENTURE+ v1.8' -ForegroundColor Green }
    Write-Host '   Freesm 3.0.0 / Minecraft 1.20.1 / BMC4 v63 HF' -ForegroundColor Green
    Write-Host '=============================================' -ForegroundColor DarkGreen
    Write-Host '[1] INSTALAR TUDO / ATUALIZAR (Better MC + extras + World Host + Performance Lite + 3 shaders)'
    Write-Host '[2] Instalar Freesm Launcher 3.0.0 (portatil)'
    Write-Host '[3] Configurar Java 17 / instalar Temurin'
    Write-Host '[4] Importar Adventure+ Core (com validacao)'
    Write-Host '[5] Reparar (importar uma nova copia)'
    Write-Host '[6] Ajustar desempenho e RAM (guia)'
    Write-Host '[7] Jogar Minecraft'
    Write-Host '[8] Backup dos mundos'
    Write-Host '[9] Conferir atualizacoes do modpack'
    Write-Host '[10] Instalar shaders (baixo / medio / alto / todos)'
    Write-Host '[11] Abrir pasta de dados'
    Write-Host '[12] Instalar/conferir extras + World Host + Performance Lite'
    Write-Host '[13] Auditar mods e exportar inventario SHA256'
    Write-Host '[14] Abrir Freesm Launcher (perfil Minecraft Friends)'
    Write-Host '[15] Conferir/recuperar 8 arquivos originais do BMC4'
    Write-Host '[16] Aplicar/conferir Stability cumulativo (R0 a Residual)'
    Write-Host '[0] Sair'
    $option = Read-Host 'Escolha uma opcao'
    try {
        switch ($option) {
            '1' { Install-Complete }
            '2' { Install-Freesm }
            '3' { Install-Java }
            '4' { Import-Pack }
            '5' { if (Confirm 'Importar nova copia, preservando a instalacao antiga?') { Import-Pack -Repair } }
            '6' { Memory-Guide }
            '7' { Play }
            '8' { Backup-Worlds }
            '9' { Update-Guide }
            '10' { Install-Shaders }
            '11' { Start-Process explorer.exe -ArgumentList ('"' + $Data + '"') }
            '12' { Install-Complete -ExtrasOnly }
            '13' { Audit-Complete }
            '14' { Open-Freesm }
            '15' { $target=Get-TargetInstance; Repair-BaseFiles (Get-AdventureGame $target) }
            '16' {
                $target=Get-TargetInstance
                $game=Get-AdventureGame $target
                if(Confirm 'Aplicar fixes somente na instancia selecionada, com jogo fechado e backup do mundo?'){
                    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'stability\Sync-Stability.ps1') -Game $game
                    if($LASTEXITCODE -ne 0){throw 'Stability incompleto.'}
                }
            }
            '0' { }
            default { Write-Warning 'Opcao invalida.' }
        }
    } catch { Write-Host "ERRO: $($_.Exception.Message)" -ForegroundColor Red }
    if ($option -ne '0') { Read-Host 'Pressione Enter para voltar ao menu' | Out-Null }
} while ($option -ne '0')
