# Detection is read-only; no Explorer settings or file visibility changes are needed.
function Get-LiteHash([string]$Path, [ValidateSet('SHA256','SHA512')][string]$Algorithm='SHA256') {
    $resolved = (Resolve-Path -LiteralPath $Path).ProviderPath
    $stream = [IO.File]::OpenRead($resolved)
    $hasher = $null
    try {
        if ($Algorithm -eq 'SHA512') { $hasher = [Security.Cryptography.SHA512]::Create() }
        else { $hasher = [Security.Cryptography.SHA256]::Create() }
        return [BitConverter]::ToString($hasher.ComputeHash($stream)).Replace('-','').ToLowerInvariant()
    } finally { if ($hasher) { $hasher.Dispose() }; $stream.Dispose() }
}
function HashOf([string]$Path) { Get-LiteHash $Path }
function CheckHash([string]$Path, [string]$Expected) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf) -or (HashOf $Path) -ne $Expected) { throw "Arquivo diferente do testado: $Path" }
}

function Get-LiteGameDirectory([string]$Instance) {
    foreach ($name in @('minecraft','.minecraft')) {
        $game = Join-Path $Instance $name
        if (Test-Path -LiteralPath (Join-Path $game 'mods') -PathType Container) { return $game }
    }
    return $null
}

function Test-LiteJarNames([string]$Game, $Entries) {
    $files = @(Get-ChildItem -LiteralPath (Join-Path $Game 'mods') -Filter '*.jar' -File -Force)
    $known = @{}; foreach ($entry in $Entries) { $known[$entry.filename] = $entry }
    foreach ($entry in $Entries) {
        if (-not $entry.optional -and -not (Test-Path -LiteralPath (Join-Path $Game ('mods\'+$entry.filename)) -PathType Leaf)) { return $false }
    }
    foreach ($file in $files) { if (-not $known.ContainsKey($file.Name)) { return $false } }
    return $true
}

function Get-PrismInstanceRoots([string[]]$DataRoots) {
    if (-not $DataRoots) {
        $DataRoots = @((Join-Path $env:APPDATA 'PrismLauncher'), (Join-Path $env:LOCALAPPDATA 'PrismLauncher'))
        foreach ($process in @(Get-Process -Name prismlauncher -ErrorAction SilentlyContinue)) {
            try { if ($process.Path) { $DataRoots += Split-Path $process.Path -Parent } } catch { }
        }
    }
    $found = @{}
    foreach ($dataRoot in $DataRoots) {
        if (-not $dataRoot -or -not (Test-Path -LiteralPath $dataRoot -PathType Container)) { continue }
        $dataRoot = (Resolve-Path -LiteralPath $dataRoot).Path
        $instanceDir = 'instances'
        $config = Join-Path $dataRoot 'prismlauncher.cfg'
        if (Test-Path -LiteralPath $config -PathType Leaf) {
            $text = Get-Content -LiteralPath $config -Raw -Encoding UTF8
            $match = [regex]::Match($text,'(?m)^InstanceDir=(.*)$')
            if ($match.Success) { $instanceDir = $match.Groups[1].Value.Trim().Trim('"') }
        }
        if (-not $instanceDir -or $instanceDir.StartsWith('@')) { continue }
        $instanceDir = [Environment]::ExpandEnvironmentVariables($instanceDir)
        if (-not [IO.Path]::IsPathRooted($instanceDir)) { $instanceDir = Join-Path $dataRoot $instanceDir }
        if (Test-Path -LiteralPath $instanceDir -PathType Container) {
            $resolved = (Resolve-Path -LiteralPath $instanceDir).Path
            $found[$resolved] = $resolved
        }
    }
    return @($found.Values | Sort-Object)
}

function Find-LiteInstances([string[]]$Roots, $Manifest) {
    $found = @{}
    foreach ($root in $Roots) {
        foreach ($folder in @(Get-ChildItem -LiteralPath $root -Directory -Force)) {
            if (-not (Test-Path -LiteralPath (Join-Path $folder.FullName 'mmc-pack.json') -PathType Leaf)) { continue }
            $game = Get-LiteGameDirectory $folder.FullName
            if (-not $game) { continue }
            $kind = $null
            if (Test-LiteJarNames $game $Manifest.target) { $kind = 'ready' }
            elseif (Test-LiteJarNames $game $Manifest.base) { $kind = 'base' }
            if (-not $kind) { continue }
            $name = $folder.Name
            $config = Join-Path $folder.FullName 'instance.cfg'
            if (Test-Path -LiteralPath $config -PathType Leaf) {
                $match = [regex]::Match((Get-Content -LiteralPath $config -Raw -Encoding UTF8),'(?m)^name=(.*)$')
                if ($match.Success) { $name = $match.Groups[1].Value.Trim() }
            }
            $found[$folder.FullName] = [pscustomobject]@{name=$name; path=$folder.FullName; game=$game; kind=$kind}
        }
    }
    return @($found.Values | Sort-Object path)
}

function Select-LiteInstance($Candidates, [switch]$NonInteractive) {
    $pool = @($Candidates | Where-Object kind -eq 'ready')
    if (-not $pool.Count) { $pool = @($Candidates) }
    if ($pool.Count -eq 1) {
        Write-Host ('Instancia detectada: '+$pool[0].name) -ForegroundColor Cyan
        return $pool[0].path
    }
    if ($NonInteractive) { throw "Deteccao encontrou $($pool.Count) instancias compativeis. Informe SourceInstance para escolher explicitamente." }
    if ($pool.Count) {
        Write-Host 'Encontrei mais de uma instancia. Digite somente o numero:'
        for ($index=0; $index -lt $pool.Count; $index++) { Write-Host (('[{0}] {1}' -f ($index+1),$pool[$index].name)) }
    } else {
        Write-Host 'Nao encontrei automaticamente uma Import compativel.'
        Write-Host 'No Prism, clique em Pasta e copie o endereco. Voce pode colar aqui, mesmo que a pasta esteja oculta.'
    }
    $answer = (Read-Host 'Numero ou endereco da pasta').Trim().Trim('"')
    $number = 0
    if ([int]::TryParse($answer,[ref]$number)) {
        if ($number -lt 1 -or $number -gt $pool.Count) { throw 'Numero de instancia invalido. Execute novamente.' }
        return $pool[$number-1].path
    }
    if (-not $answer) { throw 'Nenhuma pasta informada; nada alterado.' }
    return $answer
}

function Confirm-LiteTarget([string]$Game, $Manifest) {
    if (-not (Test-LiteJarNames $Game $Manifest.target)) { return $false }
    foreach ($entry in $Manifest.target) { CheckHash (Join-Path $Game ('mods\'+$entry.filename)) $entry.sha256 }
    return $true
}

function Save-LiteDownload([string]$Url, [string]$Path, [string]$Sha256, [string]$Sha512) {
    if (Test-Path -LiteralPath $Path -PathType Leaf) {
        CheckHash $Path $Sha256
    } else {
        $uri = [uri]$Url
        if ($uri.Scheme -ne 'https' -or $uri.Host -notin @('cdn.modrinth.com','mediafilez.forgecdn.net')) { throw 'Endereco de download nao autorizado no manifesto.' }
        $partial = $Path+'.part-'+[guid]::NewGuid().ToString('N')
        Write-Host ('Baixando '+[IO.Path]::GetFileName($Path)+' ... Aguarde a conclusao.')
        $savedProgress = $ProgressPreference
        try {
            $ProgressPreference = 'SilentlyContinue'
            Invoke-WebRequest -UseBasicParsing -Uri $Url -OutFile $partial -TimeoutSec 600
            CheckHash $partial $Sha256
            if ($Sha512 -and (Get-LiteHash $partial 'SHA512') -ne $Sha512) { throw 'SHA512 diferente do arquivo esperado.' }
            Move-Item -LiteralPath $partial -Destination $Path
        } catch {
            throw ('Nao foi possivel concluir o download de '+[IO.Path]::GetFileName($Path)+'. Verifique a internet e execute novamente. Detalhe: '+$_.Exception.Message)
        } finally { $ProgressPreference = $savedProgress }
    }
    if ($Sha512 -and (Get-LiteHash $Path 'SHA512') -ne $Sha512) { throw ('SHA512 diferente: '+[IO.Path]::GetFileName($Path)) }
}
