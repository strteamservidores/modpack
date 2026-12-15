# Helpers for updating an already working Forge instance. Windows PowerShell 5.1.
function Get-ForgeJarInfo([string]$Path) {
    Add-Type -AssemblyName System.IO.Compression,System.IO.Compression.FileSystem
    $z=[IO.Compression.ZipFile]::OpenRead($Path); $reader=$null
    try {
        $ids=@(); $deps=@()
        $entry=$z.GetEntry('META-INF/mods.toml')
        if($entry){
            $reader=New-Object IO.StreamReader($entry.Open()); $toml=$reader.ReadToEnd()
            foreach($b in [regex]::Matches($toml,'(?ms)^[ \t]*\[\[[ \t]*mods[ \t]*\]\][ \t]*(?:#[^\r\n]*)?\r?\n(.*?)(?=^[ \t]*\[|\z)')){
                $match=[regex]::Match($b.Groups[1].Value,'(?m)^\s*modId\s*=\s*["'']([^"'']+)["'']')
                if($match.Success){$ids+=$match.Groups[1].Value}
            }
            foreach($b in [regex]::Matches($toml,'(?ms)^[ \t]*\[\[[ \t]*dependencies\.[^\]\r\n]+\]\][ \t]*(?:#[^\r\n]*)?\r?\n(.*?)(?=^[ \t]*\[|\z)')){
                $body=$b.Groups[1].Value
                $match=[regex]::Match($body,'(?m)^\s*modId\s*=\s*["'']([^"'']+)["'']')
                if($match.Success -and $body -match '(?m)^\s*mandatory\s*=\s*true\b'){$deps+=$match.Groups[1].Value}
            }
        }
        return [pscustomobject]@{Name=[IO.Path]::GetFileName($Path); Path=$Path; Ids=@($ids | Select-Object -Unique); Required=@($deps | Select-Object -Unique)}
    } finally {if($reader){$reader.Dispose()};$z.Dispose()}
}
function Get-TargetInstance {
    $eligible=@(Get-Instances | Where-Object { Get-AdventureGame $_ })
    if($eligible.Count -eq 0){throw 'Nenhuma instancia Adventure+ Forge 1.20.1 localizada. Use opcao 1.'}
    if($eligible.Count -eq 1){return $eligible[0]}
    for($n=0;$n -lt $eligible.Count;$n++){Write-Host ('[{0}] {1}' -f ($n+1),$eligible[$n].Name)}
    $n=0
    if(-not [int]::TryParse((Read-Host 'Escolha a instancia Adventure+'),[ref]$n) -or $n -lt 1 -or $n -gt $eligible.Count){throw 'Instancia nao selecionada.'}
    return $eligible[$n-1]
}
function Read-InstalledMods([string]$Folder){
    foreach($jar in @(Get-ChildItem -LiteralPath $Folder -Filter '*.jar' -File)){Get-ForgeJarInfo $jar.FullName}
}
function Test-RetiredMultiplayer($Jar){
    return ($Jar.Name -match '^(?:luna_minecraft|essential|e4all|e4mc)(?:[-_.]|$)' -or $Jar.Ids -contains 'essential-container' -or $Jar.Ids -contains 'e4all' -or $Jar.Ids -contains 'e4mc_minecraft')
}
function Get-ModMatches($Mod,$Inventory){
    if ($Mod.slug -isnot [string] -or $Mod.filename -isnot [string]) { throw 'Registro de mod nao individual.' }
    # Prefer Forge ID. A similarly named addon is not the main mod.
    $known=@(switch($Mod.slug){
        'creativecore' {'creativecore'}; 'curios' {'curios'}; 'geckolib' {'geckolib'}
        'playeranimator' {'playeranimator'}; 'bendy-lib' {'bendylib';'bendy_lib'}
        'irons-lib' {'irons_lib'}; 'simple-voice-chat' {'voicechat'}; 'playerrevive' {'playerrevive'}
        'lootr' {'lootr'}; 'create' {'create'}; 'irons-spells-n-spellbooks' {'irons_spellbooks'}
        'arachnid' {'arachnid';'arachnidmod'}; 'create-repair' {'create_repair'}; 'world-host' {'world_host'}
    })
    $idMatches=@(foreach($j in $Inventory){
        if(@($j.Ids | Where-Object {$known -contains $_}).Count -gt 0){$j}
    })
    if($idMatches.Count){ $idMatches; return }
    # Exact pinned filename only; if version/ID is unknown, the downloaded JAR's
    # actual IDs will be compared against the installed inventory before copying.
    foreach($j in $Inventory){if($j.Name -eq $Mod.filename -and $j.Ids.Count -gt 0){$j}}
}
function Get-PinnedExtra($Mod,[string]$Folder){
    if($Mod.slug -eq 'world-host'){
        $v=Invoke-RestMethod -Uri 'https://api.modrinth.com/v2/version/kQaptuIo' -UserAgent 'MinecraftFriends-Setup/2.1.0 (personal installer)' -TimeoutSec 60
        if($v.id -ne 'kQaptuIo' -or $v.project_id -ne '2AIZDfYo' -or $v.game_versions -notcontains '1.20.1' -or $v.loaders -notcontains 'forge'){throw 'Metadados inesperados do World Host.'}
        $files=@($v.files | Where-Object {$_.primary -and $_.filename -eq $Mod.filename})
        if($files.Count -ne 1 -or $files[0].hashes.sha512 -notmatch '^[a-fA-F0-9]{128}
        # Published Forge/NeoForge 1.20.1 version, not a moving latest release.
        $v=Invoke-RestMethod -Uri 'https://api.modrinth.com/v2/version/hpjarT3P' -UserAgent 'MinecraftFriends-Setup/1.8 (personal installer)' -TimeoutSec 60
        if($v.project_id -ne 'G3K7UdxY' -or $v.game_versions -notcontains '1.20.1' -or $v.loaders -notcontains 'forge'){throw 'Metadados inesperados do Create Repair.'}
        $f=@($v.files | Where-Object {$_.filename -eq $Mod.filename})
        if($f.Count -ne 1 -or $f[0].hashes.sha512 -notmatch '^[a-fA-F0-9]{128}$'){throw 'Arquivo ou SHA512 esperado do Create Repair ausente.'}
        $f=$f[0]
        if(([uri]$f.url).Scheme -ne 'https' -or ([uri]$f.url).Host -ne 'cdn.modrinth.com'){throw 'Origem inesperada do Create Repair.'}
        $dest=Join-Path $Folder $Mod.filename
        if((Test-Path -LiteralPath $dest) -and (Get-FileHash -LiteralPath $dest -Algorithm SHA512).Hash -eq $f.hashes.sha512){return $dest}
        $tmp="$dest.part"
        try {
            Invoke-WebRequest -UseBasicParsing -Uri $f.url -OutFile $tmp -TimeoutSec 240
            if((Get-FileHash -LiteralPath $tmp -Algorithm SHA512).Hash -ne $f.hashes.sha512){throw 'SHA512 Create Repair divergente.'}
            $info=Get-ForgeJarInfo $tmp
            if($info.Ids -notcontains 'create_repair'){throw 'ID Forge inesperado no Create Repair.'}
            Move-Item -LiteralPath $tmp -Destination $dest -Force; return $dest
        } finally {if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp -Force}}
    }
    # Pinned public CurseForge CDN path. No alternate mirrors or access-control bypass.
    $dest=Join-Path $Folder $Mod.filename
    if(Test-Path -LiteralPath $dest){return $dest}
    $fileId=[long]$Mod.fileID
    $bucket=[long][math]::Floor($fileId/1000)
    $suffix=($fileId%1000).ToString('000')
    $url='https://edge.forgecdn.net/files/'+$bucket+'/'+$suffix+'/'+[uri]::EscapeDataString($Mod.filename)
    $tmp="$dest.part"
    try{
        Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $tmp -TimeoutSec 240
        if($Mod.slug -eq 'arachnid' -and (Get-FileHash -LiteralPath $tmp -Algorithm SHA1).Hash -ne '59cab9a80d8b57459e27a879148c8e78612c4109'){throw 'SHA1 ARACHNID divergente.'}
        $info=Get-ForgeJarInfo $tmp
        if($info.Ids.Count -eq 0){throw 'JAR sem identificador Forge legivel em META-INF/mods.toml.'}
        if($Mod.slug -eq 'irons-spells-n-spellbooks' -and $info.Ids -notcontains 'irons_spellbooks'){throw ('ID inesperado para Iron Spellbooks: '+($info.Ids -join ', '))}
        Move-Item -LiteralPath $tmp -Destination $dest -Force;return $dest
    }catch{throw "Falha no download de $($Mod.name): $($_.Exception.Message). Pagina oficial: $($Mod.url)"}
    finally{if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp -Force}}
}
function Write-CompleteReport([string]$Game,$Inventory,$Report){
    $stamp=Get-Date -Format 'yyyyMMdd-HHmmss-fff'
    $reportFile=Join-Path $Cache "AdventurePlus-v2.1.0-status-$stamp.csv"
    $Report | Export-Csv -LiteralPath $reportFile -NoTypeInformation -Encoding UTF8
    $inventoryFile=Join-Path $Cache "AdventurePlus-v2.1.0-inventario-$stamp.csv"
    $Inventory | ForEach-Object {[pscustomobject]@{File=$_.Name;Ids=($_.Ids -join ';');SHA256=(Get-FileHash -LiteralPath $_.Path -Algorithm SHA256).Hash}} | Export-Csv -LiteralPath $inventoryFile -NoTypeInformation -Encoding UTF8
    Say "Relatorio: $reportFile"
    Say "Inventario: $inventoryFile"
}
function Assert-NoDuplicateIds($Inventory){
    $owners=@{}
    foreach($j in $Inventory){foreach($id in $j.Ids){if(-not $owners.ContainsKey($id)){$owners[$id]=@()};$owners[$id]+=$j.Name}}
    $dupes=@($owners.Keys | Where-Object {@($owners[$_] | Select-Object -Unique).Count -gt 1})
    if($dupes.Count){foreach($id in $dupes){Write-Warning ('ID duplicado: '+$id+' => '+($owners[$id] -join ', '))};throw 'Duplicidade de IDs Forge detectada. Nenhuma alteracao deve ser aplicada sem revisar.'}
}
function Complete-Extras([string]$Game){
    if(@(Get-Process -Name java,javaw -ErrorAction SilentlyContinue).Count){throw 'Feche o Minecraft e outros processos Java antes de alterar a instancia.'}
    $mods=Join-Path $Game 'mods'
    $store=Join-Path $Cache 'Extras-v1.5' # Reuse the prior download cache.
    New-Item -ItemType Directory -Path $store -Force | Out-Null
    [Net.ServicePointManager]::SecurityProtocol=[Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $ProgressPreference='SilentlyContinue'
    $lock = @(Read-ModLock)
    $original=@(Read-InstalledMods $mods)
    $replace=@($original | Where-Object {Test-RetiredMultiplayer $_})
    $inventory=@($original | Where-Object {$replace.Path -notcontains $_.Path})
    Assert-NoDuplicateIds $inventory
    $stage=@();$report=@();$failed=@()
    Say "Lista validada: $($lock.Count) itens individuais (11 mods/bibliotecas + Create Repair + World Host)."
    $step=0
    foreach($m in $lock){
        $step++
        Say "[$step/$($lock.Count)] Conferindo $($m.name)..."
        try{
            $found=@(Get-ModMatches $m $inventory)
            if($found.Count -gt 1){throw ('Mais de um arquivo corresponde ao mod '+$m.name+': '+($found.Name -join ', '))}
            if($found.Count -eq 1){
                $j=$found[0];if($m.slug -eq 'world-host'){
                    if($j.Name -ne $m.filename){throw 'World Host de outra versao instalado; revise antes de substituir.'}
                    $verified=Get-PinnedExtra $m $store
                    if((Get-FileHash -LiteralPath $j.Path -Algorithm SHA512).Hash -ne (Get-FileHash -LiteralPath $verified -Algorithm SHA512).Hash){throw 'World Host existente difere da versao oficial; revise antes de substituir.'}
                };if($m.slug -eq 'create-repair' -and $j.Name -ne $m.filename){throw 'Create Repair de outra versao instalado; revise antes de substituir.'};$status=if($j.Name -eq $m.filename){'PRESENTE'}else{'PRESENTE - VERSAO EXISTENTE PRESERVADA'}
            }else{
                $path=Get-PinnedExtra $m $store
                $j=Get-ForgeJarInfo $path
                if($j.Ids.Count -eq 0){throw 'JAR sem mod ID Forge.'}
                if($m.slug -eq 'create-repair' -and $j.Ids -notcontains 'create_repair'){throw 'ID inesperado para Create Repair.'}
                if($m.slug -eq 'irons-spells-n-spellbooks' -and $j.Ids -notcontains 'irons_spellbooks'){throw ('ID inesperado para Iron Spellbooks: '+($j.Ids -join ', '))}
                if($m.slug -eq 'arachnid' -and (Get-FileHash -LiteralPath $path -Algorithm SHA1).Hash -ne '59cab9a80d8b57459e27a879148c8e78612c4109'){throw 'SHA1 ARACHNID divergente.'}
                $overlap=@($inventory | Where-Object {$other=$_; @($j.Ids | Where-Object {$other.Ids -contains $_}).Count -gt 0})
                if($overlap.Count){
                    if($overlap.Count -ne 1 -or @($j.Ids | Where-Object {$overlap[0].Ids -notcontains $_}).Count){throw 'Colisao parcial de IDs Forge.'}
                    $j=$overlap[0];$status='PRESENTE - ID FORGE IDENTICO'
                }else{
                    if(Test-Path -LiteralPath (Join-Path $mods $j.Name)){throw 'Arquivo de destino ja existe; nao sera sobrescrito.'}
                    $stage+=$j;$inventory+=$j;$status='PRONTO PARA INSTALAR'
                }
            }
            $report+=[pscustomobject]@{Mod=$m.name;Status=$status;Arquivo=$j.Name;Ids=($j.Ids -join ';');Detalhe=''}
            Say "$($m.name): $status ($($j.Name))"
        }catch{
            $failed+=$m.name;$report+=[pscustomobject]@{Mod=$m.name;Status='PENDENTE';Arquivo='';Ids='';Detalhe=$_.Exception.Message};Write-Warning ("$($m.name): $($_.Exception.Message)")
        }
    }
    # Fail closed: do not modify the working instance if any requested extra failed.
    if($failed.Count){Write-CompleteReport $Game $original $report;throw ('Mods pendentes: '+($failed -join ', ')+'. Nenhum mod alterado; downloads concluidos ficam no cache.')}
    Assert-NoDuplicateIds $inventory
    # Refuse to retire a mod that another top-level JAR explicitly requires.
    $retiredIds=@($replace | ForEach-Object {$_.Ids})
    $remainingIds=@($inventory | ForEach-Object {$_.Ids})
    foreach($j in $inventory){
        foreach($dep in $j.Required){
            if($retiredIds -contains $dep -and $remainingIds -notcontains $dep){throw "Dependencia obrigatoria de multiplayer: $($j.Name) => $dep. Nenhum mod alterado."}
        }
    }
    # Report declared dependencies not visible at top level; Forge may supply bundled JarJar libraries.
    $allIds=@('minecraft','forge')+@($inventory | ForEach-Object {$_.Ids})
    foreach($j in $stage){foreach($dep in $j.Required){if($allIds -notcontains $dep){Write-Warning "Dependencia declarada nao visivel no nivel principal: $($j.Name) => $dep. Pode estar embutida (JarJar); valide no Forge."}}}
    $backup=Join-Path (Join-Path $Root 'Backups') ('AdventurePlus-v2.1.0-'+(Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
    New-Item -ItemType Directory -Path $backup -Force | Out-Null
    $saves=Join-Path $Game 'saves'
    if(Test-Path -LiteralPath $saves){Copy-Item -LiteralPath $saves -Destination (Join-Path $backup 'saves') -Recurse}
    $removed=Join-Path $backup 'mods-substituidos';New-Item -ItemType Directory -Path $removed -Force | Out-Null
    $moved=@();$added=@()
    try{
        foreach($j in $replace){Move-Item -LiteralPath $j.Path -Destination (Join-Path $removed $j.Name);$moved+=$j;Say "Substituido (backup): $($j.Name)"}
        foreach($j in $stage){$dest=Join-Path $mods $j.Name;$added+=$dest;Copy-Item -LiteralPath $j.Path -Destination $dest; if((Get-FileHash -LiteralPath $dest).Hash -ne (Get-FileHash -LiteralPath $j.Path).Hash){throw 'Falha de integridade na copia.'}}
        $final=@(Read-InstalledMods $mods);Assert-NoDuplicateIds $final
        foreach($r in $report){if(-not @($final | Where-Object Name -eq $r.Arquivo).Count){throw "Arquivo ausente apos copia: $($r.Arquivo)"};if($r.Status -eq 'PRONTO PARA INSTALAR'){$r.Status='INSTALADO'}}
    }catch{
        foreach($p in $added){if(Test-Path -LiteralPath $p){Remove-Item -LiteralPath $p -Force}}
        foreach($j in $moved){Move-Item -LiteralPath (Join-Path $removed $j.Name) -Destination $j.Path}
        throw
    }
    Write-CompleteReport $Game $final $report
    Say "Mods solicitados localizados: $($report.Count)/$($lock.Count) (inclui bibliotecas). Backup: $backup"
    Write-Host 'A auditoria de arquivos nao garante compatibilidade de versoes/mixins. Teste em mundo novo antes de abrir o mundo anterior.'
}
function Install-Complete([switch]$ExtrasOnly){
    if(-not $ExtrasOnly){
        Install-Freesm
        New-FriendsShortcut
        if(-not @(Get-Instances | Where-Object {Get-AdventureGame $_}).Count){
            Say 'Nova instalacao: conclua as janelas iniciais do Freesm. Use Java 17 e uma conta licenciada.'
            Import-Pack
        }
    }
    $item=Get-TargetInstance;$game=Get-AdventureGame $item
    Say "Instancia selecionada: $($item.Name)"
    Write-Host 'Feche o jogo. Os mundos existentes serao copiados para backup antes de modificar mods.'
    if(-not (Confirm 'Continuar nesta instancia?')){return}
    $extraError=$null;$shaderError=$null;$baseError=$null
    try{Repair-BaseFiles $game}catch{$baseError=$_.Exception.Message;Write-Warning $baseError}
    try{Complete-Extras $game}catch{$extraError=$_.Exception.Message;Write-Warning $extraError}
    if(-not $ExtrasOnly){try{Install-Shaders -TargetGame $game -All}catch{$shaderError=$_.Exception.Message;Write-Warning $shaderError}}
    if($baseError -or $extraError -or $shaderError){throw "INSTALACAO INCOMPLETA. Base: $baseError | Mods: $extraError | Shaders: $shaderError. Corrija as pendencias e rode novamente."}
    $stabilityScript=Join-Path $PSScriptRoot 'stability\Sync-Stability.ps1'
    if(!(Test-Path -LiteralPath $stabilityScript -PathType Leaf)){throw 'Payload Stability ausente; release incompleta.'}
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $stabilityScript -Game $game
    if($LASTEXITCODE -ne 0){throw 'Stability incompleto; consulte o erro acima. Nao abra o mundo antes de resolver.'}
    Say 'Arquivos solicitados conferidos. Teste Forge primeiro sem shaders; depois escolha o shader no jogo.'
    Write-Host 'Create Repair e World Host incluidos; multiplayer anterior movido para backup. Teste novo mundo sem shaders. Multiplayer ainda em homologacao.'
}

function Audit-Complete {
    $item=Get-TargetInstance;$game=Get-AdventureGame $item
    $inventory=@(Read-InstalledMods (Join-Path $game 'mods'))
    $lock = @(Read-ModLock)
    $report=@();$missing=0
    foreach($m in $lock){
        $found=@(Get-ModMatches $m $inventory)
        $status=if($found.Count -eq 1){'PRESENTE'}elseif($found.Count -gt 1){'POSSIVEL DUPLICIDADE'}else{'NAO LOCALIZADO'}
        if($found.Count -eq 1 -and $m.slug -eq 'world-host' -and $found[0].Name -ne $m.filename){$status='VERSAO DIVERGENTE';$missing++} elseif($found.Count -ne 1){$missing++}
        $report+=[pscustomobject]@{Mod=$m.name;Status=$status;Arquivo=($found.Name -join ';');Ids=(($found | ForEach-Object {$_.Ids}) -join ';');Detalhe='Auditoria local'}
        Write-Host "$($m.name): $status ($($found.Name -join ', '))"
    }
    Write-CompleteReport $game $inventory $report
    Assert-NoDuplicateIds $inventory
    if(@($inventory | Where-Object {Test-RetiredMultiplayer $_}).Count){throw 'Mod de multiplayer anterior ativo. Execute opcao 1 para mover para backup.'}
    Repair-BaseFiles $game -AuditOnly
    $shaderFolder=Join-Path $game 'shaderpacks'
    if(Test-Path -LiteralPath $shaderFolder){Say 'Shaders ZIP localizados:';Get-ChildItem -LiteralPath $shaderFolder -Filter '*.zip' -File | ForEach-Object {Write-Host $_.Name}}
    if($missing){throw "$missing itens ausentes ou ambiguos. Use opcao 1 ou 12."}
    Say 'Todos os mods solicitados localizados. A compatibilidade em execucao ainda depende do teste no Forge.'
}
){throw 'Arquivo ou SHA512 esperado do World Host ausente.'}
        $f=$files[0]
        if(([uri]$f.url).Scheme -ne 'https' -or ([uri]$f.url).Host -ne 'cdn.modrinth.com'){throw 'Origem inesperada do World Host.'}
        $dest=Join-Path $Folder $Mod.filename
        if((Test-Path -LiteralPath $dest) -and (Get-FileHash -LiteralPath $dest -Algorithm SHA512).Hash -eq $f.hashes.sha512){
            if((Get-ForgeJarInfo $dest).Ids -notcontains 'world_host'){throw 'ID Forge inesperado no World Host em cache.'}
            return $dest
        }
        $tmp=Join-Path $Folder ('world-host-'+[guid]::NewGuid().ToString('N')+'.part')
        try {
            Invoke-WebRequest -UseBasicParsing -Uri $f.url -OutFile $tmp -TimeoutSec 240
            if((Get-FileHash -LiteralPath $tmp -Algorithm SHA512).Hash -ne $f.hashes.sha512){throw 'SHA512 World Host divergente.'}
            if((Get-ForgeJarInfo $tmp).Ids -notcontains 'world_host'){throw 'ID Forge inesperado no World Host.'}
            [IO.File]::Copy($tmp,$dest,$true)
            return $dest
        } finally {if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp -Force}}
    }
    if($Mod.slug -eq 'create-repair'){
        # Published Forge/NeoForge 1.20.1 version, not a moving latest release.
        $v=Invoke-RestMethod -Uri 'https://api.modrinth.com/v2/version/hpjarT3P' -UserAgent 'MinecraftFriends-Setup/1.8 (personal installer)' -TimeoutSec 60
        if($v.project_id -ne 'G3K7UdxY' -or $v.game_versions -notcontains '1.20.1' -or $v.loaders -notcontains 'forge'){throw 'Metadados inesperados do Create Repair.'}
        $f=@($v.files | Where-Object {$_.filename -eq $Mod.filename})
        if($f.Count -ne 1 -or $f[0].hashes.sha512 -notmatch '^[a-fA-F0-9]{128}$'){throw 'Arquivo ou SHA512 esperado do Create Repair ausente.'}
        $f=$f[0]
        if(([uri]$f.url).Scheme -ne 'https' -or ([uri]$f.url).Host -ne 'cdn.modrinth.com'){throw 'Origem inesperada do Create Repair.'}
        $dest=Join-Path $Folder $Mod.filename
        if((Test-Path -LiteralPath $dest) -and (Get-FileHash -LiteralPath $dest -Algorithm SHA512).Hash -eq $f.hashes.sha512){return $dest}
        $tmp="$dest.part"
        try {
            Invoke-WebRequest -UseBasicParsing -Uri $f.url -OutFile $tmp -TimeoutSec 240
            if((Get-FileHash -LiteralPath $tmp -Algorithm SHA512).Hash -ne $f.hashes.sha512){throw 'SHA512 Create Repair divergente.'}
            $info=Get-ForgeJarInfo $tmp
            if($info.Ids -notcontains 'create_repair'){throw 'ID Forge inesperado no Create Repair.'}
            Move-Item -LiteralPath $tmp -Destination $dest -Force; return $dest
        } finally {if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp -Force}}
    }
    # Pinned public CurseForge CDN path. No alternate mirrors or access-control bypass.
    $dest=Join-Path $Folder $Mod.filename
    if(Test-Path -LiteralPath $dest){return $dest}
    $fileId=[long]$Mod.fileID
    $bucket=[long][math]::Floor($fileId/1000)
    $suffix=($fileId%1000).ToString('000')
    $url='https://edge.forgecdn.net/files/'+$bucket+'/'+$suffix+'/'+[uri]::EscapeDataString($Mod.filename)
    $tmp="$dest.part"
    try{
        Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $tmp -TimeoutSec 240
        if($Mod.slug -eq 'arachnid' -and (Get-FileHash -LiteralPath $tmp -Algorithm SHA1).Hash -ne '59cab9a80d8b57459e27a879148c8e78612c4109'){throw 'SHA1 ARACHNID divergente.'}
        $info=Get-ForgeJarInfo $tmp
        if($info.Ids.Count -eq 0){throw 'JAR sem identificador Forge legivel em META-INF/mods.toml.'}
        if($Mod.slug -eq 'irons-spells-n-spellbooks' -and $info.Ids -notcontains 'irons_spellbooks'){throw ('ID inesperado para Iron Spellbooks: '+($info.Ids -join ', '))}
        Move-Item -LiteralPath $tmp -Destination $dest -Force;return $dest
    }catch{throw "Falha no download de $($Mod.name): $($_.Exception.Message). Pagina oficial: $($Mod.url)"}
    finally{if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp -Force}}
}
function Write-CompleteReport([string]$Game,$Inventory,$Report){
    $stamp=Get-Date -Format 'yyyyMMdd-HHmmss-fff'
    $reportFile=Join-Path $Cache "AdventurePlus-v1.8-status-$stamp.csv"
    $Report | Export-Csv -LiteralPath $reportFile -NoTypeInformation -Encoding UTF8
    $inventoryFile=Join-Path $Cache "AdventurePlus-v1.8-inventario-$stamp.csv"
    $Inventory | ForEach-Object {[pscustomobject]@{File=$_.Name;Ids=($_.Ids -join ';');SHA256=(Get-FileHash -LiteralPath $_.Path -Algorithm SHA256).Hash}} | Export-Csv -LiteralPath $inventoryFile -NoTypeInformation -Encoding UTF8
    Say "Relatorio: $reportFile"
    Say "Inventario: $inventoryFile"
}
function Assert-NoDuplicateIds($Inventory){
    $owners=@{}
    foreach($j in $Inventory){foreach($id in $j.Ids){if(-not $owners.ContainsKey($id)){$owners[$id]=@()};$owners[$id]+=$j.Name}}
    $dupes=@($owners.Keys | Where-Object {@($owners[$_] | Select-Object -Unique).Count -gt 1})
    if($dupes.Count){foreach($id in $dupes){Write-Warning ('ID duplicado: '+$id+' => '+($owners[$id] -join ', '))};throw 'Duplicidade de IDs Forge detectada. Nenhuma alteracao deve ser aplicada sem revisar.'}
}
function Complete-Extras([string]$Game){
    if(@(Get-Process -Name java,javaw -ErrorAction SilentlyContinue).Count){throw 'Feche o Minecraft e outros processos Java antes de alterar a instancia.'}
    $mods=Join-Path $Game 'mods'
    $store=Join-Path $Cache 'Extras-v1.5' # Reuse the prior download cache.
    New-Item -ItemType Directory -Path $store -Force | Out-Null
    [Net.ServicePointManager]::SecurityProtocol=[Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $ProgressPreference='SilentlyContinue'
    $lock = @(Read-ModLock)
    $original=@(Read-InstalledMods $mods)
    $replace=@($original | Where-Object {$_.Name -match '^e4all(?:[-_.]|$)' -or $_.Ids -contains 'e4all'})
    $inventory=@($original | Where-Object {$replace.Path -notcontains $_.Path})
    Assert-NoDuplicateIds $inventory
    $stage=@();$report=@();$failed=@()
    Say "Lista validada: $($lock.Count) itens individuais (11 mods/bibliotecas + Create Repair)."
    $step=0
    foreach($m in $lock){
        $step++
        Say "[$step/$($lock.Count)] Conferindo $($m.name)..."
        try{
            $found=@(Get-ModMatches $m $inventory)
            if($found.Count -gt 1){throw ('Mais de um arquivo corresponde ao mod '+$m.name+': '+($found.Name -join ', '))}
            if($found.Count -eq 1){
                $j=$found[0];if($m.slug -eq 'create-repair' -and $j.Name -ne $m.filename){throw 'Create Repair de outra versao instalado; revise antes de substituir.'};$status=if($j.Name -eq $m.filename){'PRESENTE'}else{'PRESENTE - VERSAO EXISTENTE PRESERVADA'}
            }else{
                $path=Get-PinnedExtra $m $store
                $j=Get-ForgeJarInfo $path
                if($j.Ids.Count -eq 0){throw 'JAR sem mod ID Forge.'}
                if($m.slug -eq 'create-repair' -and $j.Ids -notcontains 'create_repair'){throw 'ID inesperado para Create Repair.'}
                if($m.slug -eq 'irons-spells-n-spellbooks' -and $j.Ids -notcontains 'irons_spellbooks'){throw ('ID inesperado para Iron Spellbooks: '+($j.Ids -join ', '))}
                if($m.slug -eq 'arachnid' -and (Get-FileHash -LiteralPath $path -Algorithm SHA1).Hash -ne '59cab9a80d8b57459e27a879148c8e78612c4109'){throw 'SHA1 ARACHNID divergente.'}
                $overlap=@($inventory | Where-Object {$other=$_; @($j.Ids | Where-Object {$other.Ids -contains $_}).Count -gt 0})
                if($overlap.Count){
                    if($overlap.Count -ne 1 -or @($j.Ids | Where-Object {$overlap[0].Ids -notcontains $_}).Count){throw 'Colisao parcial de IDs Forge.'}
                    $j=$overlap[0];$status='PRESENTE - ID FORGE IDENTICO'
                }else{
                    if(Test-Path -LiteralPath (Join-Path $mods $j.Name)){throw 'Arquivo de destino ja existe; nao sera sobrescrito.'}
                    $stage+=$j;$inventory+=$j;$status='PRONTO PARA INSTALAR'
                }
            }
            $report+=[pscustomobject]@{Mod=$m.name;Status=$status;Arquivo=$j.Name;Ids=($j.Ids -join ';');Detalhe=''}
            Say "$($m.name): $status ($($j.Name))"
        }catch{
            $failed+=$m.name;$report+=[pscustomobject]@{Mod=$m.name;Status='PENDENTE';Arquivo='';Ids='';Detalhe=$_.Exception.Message};Write-Warning ("$($m.name): $($_.Exception.Message)")
        }
    }
    # Fail closed: do not modify the working instance if any requested extra failed.
    if($failed.Count){Write-CompleteReport $Game $original $report;throw ('Mods pendentes: '+($failed -join ', ')+'. Nenhum mod alterado; downloads concluidos ficam no cache.')}
    Assert-NoDuplicateIds $inventory
    # Report declared dependencies not visible at top level; Forge may supply bundled JarJar libraries.
    $allIds=@('minecraft','forge')+@($inventory | ForEach-Object {$_.Ids})
    foreach($j in $stage){foreach($dep in $j.Required){if($allIds -notcontains $dep){Write-Warning "Dependencia declarada nao visivel no nivel principal: $($j.Name) => $dep. Pode estar embutida (JarJar); valide no Forge."}}}
    $backup=Join-Path (Join-Path $Root 'Backups') ('AdventurePlus-v1.8-'+(Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
    New-Item -ItemType Directory -Path $backup -Force | Out-Null
    $saves=Join-Path $Game 'saves'
    if(Test-Path -LiteralPath $saves){Copy-Item -LiteralPath $saves -Destination (Join-Path $backup 'saves') -Recurse}
    $removed=Join-Path $backup 'mods-substituidos';New-Item -ItemType Directory -Path $removed -Force | Out-Null
    $moved=@();$added=@()
    try{
        foreach($j in $replace){Move-Item -LiteralPath $j.Path -Destination (Join-Path $removed $j.Name);$moved+=$j;Say "Substituido (backup): $($j.Name)"}
        foreach($j in $stage){$dest=Join-Path $mods $j.Name;$added+=$dest;Copy-Item -LiteralPath $j.Path -Destination $dest; if((Get-FileHash -LiteralPath $dest).Hash -ne (Get-FileHash -LiteralPath $j.Path).Hash){throw 'Falha de integridade na copia.'}}
        $final=@(Read-InstalledMods $mods);Assert-NoDuplicateIds $final
        foreach($r in $report){if(-not @($final | Where-Object Name -eq $r.Arquivo).Count){throw "Arquivo ausente apos copia: $($r.Arquivo)"};if($r.Status -eq 'PRONTO PARA INSTALAR'){$r.Status='INSTALADO'}}
    }catch{
        foreach($p in $added){if(Test-Path -LiteralPath $p){Remove-Item -LiteralPath $p -Force}}
        foreach($j in $moved){Move-Item -LiteralPath (Join-Path $removed $j.Name) -Destination $j.Path}
        throw
    }
    Write-CompleteReport $Game $final $report
    Say "Mods solicitados localizados: $($report.Count)/$($lock.Count) (inclui bibliotecas). Backup: $backup"
    Write-Host 'A auditoria de arquivos nao garante compatibilidade de versoes/mixins. Teste em mundo novo antes de abrir o mundo anterior.'
}
function Install-Complete([switch]$ExtrasOnly){
    if(-not $ExtrasOnly){
        Install-Freesm
        New-FriendsShortcut
        if(-not @(Get-Instances | Where-Object {Get-AdventureGame $_}).Count){
            Say 'Nova instalacao: conclua as janelas iniciais do Freesm. Use Java 17 e uma conta licenciada.'
            Import-Pack
        }
    }
    $item=Get-TargetInstance;$game=Get-AdventureGame $item
    Say "Instancia selecionada: $($item.Name)"
    Write-Host 'Feche o jogo. Os mundos existentes serao copiados para backup antes de modificar mods.'
    if(-not (Confirm 'Continuar nesta instancia?')){return}
    $extraError=$null;$shaderError=$null;$baseError=$null
    try{Repair-BaseFiles $game}catch{$baseError=$_.Exception.Message;Write-Warning $baseError}
    try{Complete-Extras $game}catch{$extraError=$_.Exception.Message;Write-Warning $extraError}
    if(-not $ExtrasOnly){try{Install-Shaders -TargetGame $game -All}catch{$shaderError=$_.Exception.Message;Write-Warning $shaderError}}
    if($baseError -or $extraError -or $shaderError){throw "INSTALACAO INCOMPLETA. Base: $baseError | Mods: $extraError | Shaders: $shaderError. Corrija as pendencias e rode novamente."}
    $stabilityScript=Join-Path $PSScriptRoot 'stability\Sync-Stability.ps1'
    if(!(Test-Path -LiteralPath $stabilityScript -PathType Leaf)){throw 'Payload Stability ausente; release incompleta.'}
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $stabilityScript -Game $game
    if($LASTEXITCODE -ne 0){throw 'Stability incompleto; consulte o erro acima. Nao abra o mundo antes de resolver.'}
    Say 'Arquivos solicitados conferidos. Teste Forge primeiro sem shaders; depois escolha o shader no jogo.'
    Write-Host 'Create Repair e Stability incluidos; World Host em homologacao. Teste novo mundo sem shaders.'
}

function Audit-Complete {
    $item=Get-TargetInstance;$game=Get-AdventureGame $item
    $inventory=@(Read-InstalledMods (Join-Path $game 'mods'))
    $lock = @(Read-ModLock)
    $report=@();$missing=0
    foreach($m in $lock){
        $found=@(Get-ModMatches $m $inventory)
        $status=if($found.Count -eq 1){'PRESENTE'}elseif($found.Count -gt 1){'POSSIVEL DUPLICIDADE'}else{'NAO LOCALIZADO'}
        if($found.Count -ne 1){$missing++}
        $report+=[pscustomobject]@{Mod=$m.name;Status=$status;Arquivo=($found.Name -join ';');Ids=(($found | ForEach-Object {$_.Ids}) -join ';');Detalhe='Auditoria local'}
        Write-Host "$($m.name): $status ($($found.Name -join ', '))"
    }
    Write-CompleteReport $game $inventory $report
    Assert-NoDuplicateIds $inventory
    if(@($inventory | Where-Object {$_.Name -match '^e4all(?:[-_.]|$)' -or $_.Ids -contains 'e4all'}).Count){throw 'e4all ativo encontrado. Execute opcao 1 para mover para backup.'}
    Repair-BaseFiles $game -AuditOnly
    $shaderFolder=Join-Path $game 'shaderpacks'
    if(Test-Path -LiteralPath $shaderFolder){Say 'Shaders ZIP localizados:';Get-ChildItem -LiteralPath $shaderFolder -Filter '*.zip' -File | ForEach-Object {Write-Host $_.Name}}
    if($missing){throw "$missing itens ausentes ou ambiguos. Use opcao 1 ou 12."}
    Say 'Todos os mods solicitados localizados. A compatibilidade em execucao ainda depende do teste no Forge.'
}
