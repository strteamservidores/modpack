# Recover the eight exact BMC4 files reported missing by the launcher.
function Read-BaseRepairLock {
    $parsed=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'base-repair-lock.json') -Raw | ConvertFrom-Json
    $rows=@($parsed)
    if($rows.Count -ne 8){throw 'Lista de reparo BMC4 invalida.'}
    foreach($r in $rows){
        if($r.filename -isnot [string] -or [IO.Path]::GetFileName($r.filename) -ne $r.filename -or $r.sha1 -notmatch '^[a-fA-F0-9]{40}$' -or $r.folder -notin @('mods','resourcepacks') -or [long]$r.fileID -le 0){throw 'Registro invalido no reparo BMC4.'}
        Write-Output $r
    }
}
function Test-BaseHash([string]$Path,[string]$Hash){
    return ((Test-Path -LiteralPath $Path -PathType Leaf) -and (Get-FileHash -LiteralPath $Path -Algorithm SHA1).Hash -eq $Hash)
}
function Get-BaseRepairTempPath([string]$Store){
    # Windows PowerShell 5.1 treats brackets in Invoke-WebRequest -OutFile as wildcards.
    return (Join-Path $Store ('download-'+[guid]::NewGuid().ToString('N')+'.part'))
}
function Copy-BaseRepairLiteral([string]$Source,[string]$Destination,[bool]$Overwrite=$false){
    [IO.File]::Copy($Source,$Destination,$Overwrite)
}
function Test-BaseRepairPaths {
    $dir=Join-Path ([IO.Path]::GetTempPath()) ('mf-repair-test-'+[guid]::NewGuid().ToString('N'))
    [IO.Directory]::CreateDirectory($dir) | Out-Null
    try {
        $tmp=Get-BaseRepairTempPath $dir
        if([IO.Path]::GetFileName($tmp) -match '[\[\]]'){throw 'Falha: nome temporario com colchetes.'}
        [IO.File]::WriteAllText($tmp,'resourcepack regression')
        $hash=(Get-FileHash -LiteralPath $tmp -Algorithm SHA1).Hash
        $cached=Join-Path $dir 'Stay Clear V1.1 [1.20.1].zip'
        Copy-BaseRepairLiteral $tmp $cached $true
        $dest=Join-Path $dir 'climate_rivers_language_fix_v1.0 [1.20.1].zip'
        Copy-BaseRepairLiteral $cached $dest
        if(-not (Test-BaseHash $cached $hash) -or -not (Test-BaseHash $dest $hash)){throw 'Falha: copia literal e SHA1.'}
        Say 'AUTOTESTE BMC4 OK: nomes com colchetes e SHA1.'
    } finally { [IO.Directory]::Delete($dir,$true) }
}
function Repair-BaseFiles([string]$Game,[switch]$AuditOnly){
    if(-not $AuditOnly -and @(Get-Process -Name java,javaw -ErrorAction SilentlyContinue).Count){throw 'Feche Minecraft antes do reparo BMC4.'}
    $rows=@(Read-BaseRepairLock)
    $store=Join-Path $Cache 'BMC4-repair'
    $report=@();$failed=@()
    if(-not $AuditOnly){New-Item -ItemType Directory -Path $store -Force | Out-Null}
    [Net.ServicePointManager]::SecurityProtocol=[Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $ProgressPreference='SilentlyContinue'
    foreach($r in $rows){
        $folder=Join-Path $Game $r.folder
        $dest=Join-Path $folder $r.filename
        $tmp=$null;$detail=''
        try {
            if(Test-BaseHash $dest $r.sha1){$status='PRESENTE'}
            elseif(Test-Path -LiteralPath $dest){throw 'Arquivo existe com SHA1 diferente; preserve e revise manualmente.'}
            elseif(Test-Path -LiteralPath ($dest+'.disabled')){throw 'Arquivo desativado; revise antes de reativar.'}
            elseif($AuditOnly){throw 'Arquivo ausente.'}
            else {
                $cached=Join-Path $store $r.filename
                $manual=Join-Path (Join-Path $env:USERPROFILE 'Downloads') $r.filename
                if(-not (Test-BaseHash $cached $r.sha1)){
                    if(Test-BaseHash $manual $r.sha1){Copy-BaseRepairLiteral $manual $cached $true}
                    else {
                        $id=[long]$r.fileID
                        $url='https://edge.forgecdn.net/files/'+[long][math]::Floor($id/1000)+'/'+($id%1000).ToString('000')+'/'+[uri]::EscapeDataString($r.filename)
                        $tmp=Get-BaseRepairTempPath $store
                        # A restricted/unavailable file requires the official browser download.
                        Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $tmp -TimeoutSec 120
                        if(-not (Test-BaseHash $tmp $r.sha1)){throw 'SHA1 do download divergente.'}
                        Copy-BaseRepairLiteral $tmp $cached $true
                    }
                }
                if(-not (Test-BaseHash $cached $r.sha1)){throw 'SHA1 do cache divergente.'}
                if($r.folder -eq 'mods'){
                    $info=Get-ForgeJarInfo $cached
                    # A datapack JAR can legitimately lack mods.toml. Its exact SHA1 is still required.
                    $installed=@(Read-InstalledMods $folder)
                    foreach($existing in $installed){
                        if(@($info.Ids | Where-Object {$existing.Ids -contains $_}).Count){throw ('ID Forge ja presente em '+$existing.Name+'; nao sera duplicado.')}
                        if((Get-FileHash -LiteralPath $existing.Path -Algorithm SHA1).Hash -eq $r.sha1){throw ('Mesmo arquivo com nome diferente: '+$existing.Name+'; revise o nome.')}
                    }
                }
                New-Item -ItemType Directory -Path $folder -Force | Out-Null
                Copy-BaseRepairLiteral $cached $dest
                if(-not (Test-BaseHash $dest $r.sha1)){Remove-Item -LiteralPath $dest -Force;throw 'SHA1 da copia divergente.'}
                $status='RECUPERADO'
            }
            Say "$($r.filename): $status"
        } catch {
            $status='PENDENTE';$detail=$_.Exception.Message;$failed+=$r.filename
            Write-Warning "$($r.filename): $detail"
            Write-Host "Download oficial: $($r.url)"
        } finally {if($tmp -and (Test-Path -LiteralPath $tmp)){Remove-Item -LiteralPath $tmp -Force}}
        $report+=[pscustomobject]@{Arquivo=$r.filename;Pasta=$r.folder;SHA1=$r.sha1;Status=$status;Detalhe=$detail;URL=$r.url}
    }
    $out=Join-Path $Cache ('AdventurePlus-v1.8-base-'+(Get-Date -Format 'yyyyMMdd-HHmmss-fff')+'.csv')
    $report | Export-Csv -LiteralPath $out -NoTypeInformation -Encoding UTF8
    Say "Relatorio BMC4: $out"
    if($failed.Count){
        Write-Host "Para arquivos bloqueados, use os links oficiais e salve em $store ou na pasta Downloads do Windows. Rode opcao 1 ou 15 de novo. Nao use mirrors."
        throw ('Arquivos BMC4 pendentes: '+($failed -join ', '))
    }
    Say '8/8 arquivos originais BMC4 conferidos por SHA1.'
}
