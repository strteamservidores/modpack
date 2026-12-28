$ErrorActionPreference = 'Stop'
. (Join-Path (Split-Path $PSScriptRoot -Parent) 'Installer-Helpers.ps1')
$repo = Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent
$fixture = Join-Path $repo ('dist\installer-auto-tests\fixtures-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $fixture -Force | Out-Null
function Assert($Condition,[string]$Message) { if (-not $Condition) { throw $Message }; Write-Host ('PASS: '+$Message) }
function MakeInstance([string]$Root,[string]$Name,[string]$Jar,[string]$GameName='minecraft') {
    $path=Join-Path $Root $Name; $game=Join-Path $path $GameName
    New-Item -ItemType Directory -Path (Join-Path $game 'mods') -Force | Out-Null
    [IO.File]::WriteAllText((Join-Path $game ('mods\'+$Jar)),'fixture')
    [IO.File]::WriteAllText((Join-Path $path 'mmc-pack.json'),'{}')
    [IO.File]::WriteAllText((Join-Path $path 'instance.cfg'),('name='+$Name))
    return $path
}
$manifest=[pscustomobject]@{
    base=@([pscustomobject]@{filename='base.jar';optional=$false},[pscustomobject]@{filename='old-fix.jar';optional=$true});
    target=@([pscustomobject]@{filename='target.jar';sha256='';optional=$false})
}
$data=Join-Path $fixture 'Prism';$instances=Join-Path $data 'instances'
$base=MakeInstance $instances 'Import com espacos' 'base.jar' '.minecraft'
[IO.File]::SetAttributes($base,([IO.File]::GetAttributes($base) -bor [IO.FileAttributes]::Hidden))
[IO.File]::WriteAllText((Join-Path $data 'prismlauncher.cfg'),'InstanceDir=instances')
$unrelated=MakeInstance $instances 'Vanilla' 'unrelated.jar'
$roots=@(Get-PrismInstanceRoots -DataRoots @($data))
$candidates=@(Find-LiteInstances -Roots $roots -Manifest $manifest)
Assert ($candidates.Count -eq 1 -and $candidates[0].path -eq $base) 'hidden folder and .minecraft found; unrelated instance ignored'
Assert ((Select-LiteInstance -Candidates $candidates -NonInteractive) -eq $base) 'one compatible instance selected without user input'
$ready=MakeInstance $instances 'Lite ja instalada' 'target.jar'
$manifest.target[0].sha256=HashOf (Join-Path $ready 'minecraft\mods\target.jar')
$candidates=@(Find-LiteInstances -Roots $roots -Manifest $manifest)
Assert ((Select-LiteInstance -Candidates $candidates -NonInteractive) -eq $ready) 'existing Lite preferred over original base to preserve current worlds'
Assert (Confirm-LiteTarget (Get-LiteGameDirectory $ready) $manifest) 'already installed JAR hash validated'
$ready2=MakeInstance $instances 'Outra Lite' 'target.jar'
$candidates=@(Find-LiteInstances -Roots $roots -Manifest $manifest)
$rejected=$false;try{[void](Select-LiteInstance -Candidates $candidates -NonInteractive)}catch{$rejected=$true}
Assert $rejected 'ambiguous instances rejected without silently choosing a world'
function Read-Host { param($Prompt) return '2' }
$selected=Select-LiteInstance -Candidates $candidates
$readyPool=@($candidates | Where-Object kind -eq ready)
Assert ($selected -eq $readyPool[1].path) 'number menu selects the requested instance'
function Read-Host { param($Prompt) return ('"'+$base+'"') }
Assert ((Select-LiteInstance -Candidates @()) -eq $base) 'typed or pasted quoted path accepted without folder picker'
Remove-Item Function:\Read-Host
[IO.File]::WriteAllText((Join-Path $ready 'minecraft\mods\target.jar'),'corrupted')
$rejected=$false;try{[void](Confirm-LiteTarget (Get-LiteGameDirectory $ready) $manifest)}catch{$rejected=$true}
Assert $rejected 'corrupted installed JAR cannot be reported as ready'
$customData=Join-Path $fixture 'Portable Prism'
New-Item -ItemType Directory -Path $customData -Force | Out-Null
$custom=Join-Path $customData 'outros locais'
New-Item -ItemType Directory -Path $custom -Force | Out-Null
[IO.File]::WriteAllText((Join-Path $customData 'prismlauncher.cfg'),'InstanceDir=outros locais')
Assert (@(Get-PrismInstanceRoots -DataRoots @($customData))[0] -eq $custom) 'custom InstanceDir with spaces supported'
Write-Host 'PASS: automatic instance detection scenarios completed.'
