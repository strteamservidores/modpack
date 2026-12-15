param([string]$Game,[switch]$SelfTest)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.IO.Compression,System.IO.Compression.FileSystem
$lock=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'payload-lock.json') -Raw | ConvertFrom-Json
if($lock.schema -ne 1 -or @($lock.files).Count -ne 16){throw 'Payload lock invalido.'}
$seen=@{}
foreach($r in $lock.files){
 if($r.path -notmatch '^(R1-R2|R3|R4|Residual)/[^\\:]+$' -or $r.path -match '(^|/)\.\.?(/|$)' -or $seen.ContainsKey($r.path)){throw 'Caminho invalido/duplicado.'}
 $seen[$r.path]=$true
 $p=Join-Path $PSScriptRoot $r.path
 if(!(Test-Path -LiteralPath $p -PathType Leaf) -or (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash -ne $r.sha256){throw "Payload ausente ou alterado: $($r.path)"}
 if($p.EndsWith('.ps1')){$tokens=$null;$errors=$null;[System.Management.Automation.Language.Parser]::ParseFile($p,[ref]$tokens,[ref]$errors)|Out-Null;if($errors.Count){throw ($errors|Out-String)}}
}
if($SelfTest){Write-Host 'STABILITY SELFTEST OK: payload e sintaxe.';exit 0}
if([string]::IsNullOrWhiteSpace($Game)){throw 'Informe a instancia selecionada.'}
$Game=[IO.Path]::GetFullPath($Game).TrimEnd('\')
$instance=Split-Path -Parent $Game
$instances=[IO.Path]::GetFullPath((Join-Path $env:LOCALAPPDATA 'MinecraftFriends\FreesmData\instances')).TrimEnd('\')
if((Split-Path -Parent $instance) -ine $instances -or (Split-Path -Leaf $Game) -notin @('minecraft','.minecraft')){throw 'Instancia fora da pasta MinecraftFriends.'}
$pack=Get-Content -LiteralPath (Join-Path $instance 'mmc-pack.json') -Raw | ConvertFrom-Json
if(!@($pack.components|Where-Object {$_.uid -eq 'net.minecraft' -and $_.version -eq '1.20.1'}).Count -or !@($pack.components|Where-Object {$_.uid -eq 'net.minecraftforge'}).Count){throw 'Somente Forge 1.20.1.'}
if((Get-Content -LiteralPath (Join-Path $instance 'instance.cfg') -Raw) -notmatch '(?im)^name\s*=.*Adventure'){throw 'Instancia Adventure+ nao identificada.'}
if(@(Get-Process -Name java,javaw -ErrorAction SilentlyContinue).Count){throw 'Feche o Minecraft e outros processos Java.'}
$mods=Join-Path $Game 'mods'
if(!(Test-Path -LiteralPath $mods -PathType Container)){throw 'Mods ausentes.'}
# Validate all original resources and replacement targets before modifying anything.
$manifest=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'R1-R2\manifest.json') -Raw|ConvertFrom-Json
foreach($r in $manifest.patches){foreach($base in @('config','defaultconfigs')){
 $p=Join-Path $Game "$base\paxi\datapacks\$($r.name)"
 if(!(Test-Path -LiteralPath $p -PathType Leaf)){throw "Datapack original ausente: $p"}
 $h=(Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
 if($h -ne $r.before -and $h -ne $r.after){throw "Datapack diferente do auditado: $p"}
}}
foreach($base in @('config','defaultconfigs')){
 $p=Join-Path $Game "$base\paxi\datapack_load_order.json"
 if(Test-Path -LiteralPath $p){$doc=Get-Content -LiteralPath $p -Raw|ConvertFrom-Json;if($doc.PSObject.Properties['loadOrder'].Value -isnot [array]){throw "Ordem Paxi invalida: $p"}}
}
$hash=[Security.Cryptography.SHA256]::Create()
try{foreach($stage in @('R3','R4','Residual')){
 $m=Get-Content -LiteralPath (Join-Path $PSScriptRoot "$stage\manifest.json") -Raw|ConvertFrom-Json
 foreach($group in @($m.entries|Group-Object archive)){
  if($group.Name -notmatch '^mods\\[^\\/]+\.jar$'){throw 'Origem invalida.'}
  $z=[IO.Compression.ZipFile]::OpenRead((Join-Path $Game $group.Name))
  try{foreach($r in $group.Group){$e=$z.GetEntry($r.entry);if($null -eq $e){throw "Origem ausente: $($r.entry)"};$s=$e.Open();try{$h=[BitConverter]::ToString($hash.ComputeHash($s)).Replace('-','')}finally{$s.Dispose()};if($h -ne $r.sha256){throw "Origem alterada: $($r.entry)"}}}finally{$z.Dispose()}
 }
 foreach($base in @('config','defaultconfigs')){$p=Join-Path $Game "$base\paxi\datapacks\$($m.pack)";if((Test-Path -LiteralPath $p) -and (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash -ne $m.sha256){throw "Patch divergente: $p"}}
}}finally{$hash.Dispose()}
$old=@(Get-ChildItem -LiteralPath $mods -File -Filter 'justenoughbreeding*.jar')
if($old.Count -ne 1){throw 'Esperado exatamente um Just Enough Breeding.'}
$jeb='justenoughbreeding-forge-1.20.x-1.4.1.jar'
if($old[0].Name -ne $jeb -and $old[0].Name -ne 'justenoughbreeding-forge-1.20.1-3.1.2.jar'){throw "Versao JEB desconhecida: $($old[0].Name)"}
if($old[0].Name -eq $jeb -and (Get-FileHash -LiteralPath $old[0].FullName -Algorithm SHA1).Hash -ne '9fa109e39629d7856a24fff7b5a995b6b93b975b'){throw 'JEB 1.4.1 divergente.'}
$already=($old[0].Name -eq $jeb)
foreach($r in $manifest.patches){foreach($base in @('config','defaultconfigs')){if((Get-FileHash -LiteralPath (Join-Path $Game "$base\paxi\datapacks\$($r.name)") -Algorithm SHA256).Hash -ne $r.after){$already=$false}}}
$wanted=@('zz_AdventurePlus_Stability_Recipes_R3.zip','zzz_AdventurePlus_Stability_R4.zip','zzzz_AdventurePlus_Stability_Residual.zip')
foreach($base in @('config','defaultconfigs')){
 foreach($p in $wanted){if(!(Test-Path -LiteralPath (Join-Path $Game "$base\paxi\datapacks\$p"))){$already=$false}}
 $o=Join-Path $Game "$base\paxi\datapack_load_order.json"
 if(Test-Path -LiteralPath $o){$order=@((Get-Content -LiteralPath $o -Raw|ConvertFrom-Json).loadOrder);if($order.Count -lt 3 -or (($order|Select-Object -Last 3)-join '|') -cne ($wanted -join '|')){$already=$false};foreach($p in $wanted){if(@($order|Where-Object {$_ -eq $p}).Count -ne 1){$already=$false}}}else{$already=$false}
}
if($already){Write-Host 'STABILITY: todos os arquivos e ordem ja conferidos. Nenhuma alteracao.' -ForegroundColor Green;exit 0}
$backup=Join-Path $instance ('Backup-Stability-Cumulativo-'+(Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
New-Item -ItemType Directory -Path $backup|Out-Null
# Full Paxi backup and world backup before any change. Existing worlds never edited directly.
foreach($base in @('config','defaultconfigs')){New-Item -ItemType Directory -Path (Join-Path $backup $base)|Out-Null;Copy-Item -LiteralPath (Join-Path $Game "$base\paxi") -Destination (Join-Path $backup $base) -Recurse}
Copy-Item -LiteralPath $old[0].FullName -Destination (Join-Path $backup $old[0].Name)
$saves=Join-Path $Game 'saves'
if(Test-Path -LiteralPath $saves){Copy-Item -LiteralPath $saves -Destination $backup -Recurse}
$changedJeb=$false
try{
 if($old[0].Name -ne $jeb){
  $v=Invoke-RestMethod -Uri 'https://api.modrinth.com/v2/version/ZHg6qMqX'
  if($v.project_id -ne '9Pk89J3g' -or $v.loaders -notcontains 'forge' -or $v.game_versions -notcontains '1.20.1'){throw 'JEB incompativel.'}
  $f=@($v.files|Where-Object {$_.primary})
  if($f.Count -ne 1 -or $f[0].filename -ne $jeb -or $f[0].url -notmatch '^https://cdn\.modrinth\.com/' -or $f[0].hashes.sha512 -notmatch '^[0-9a-f]{128}$'){throw 'Arquivo JEB invalido.'}
  $tmp=Join-Path $backup 'jeb.download'
  Invoke-WebRequest -Uri $f[0].url -OutFile $tmp -UseBasicParsing
  if((Get-FileHash -LiteralPath $tmp -Algorithm SHA512).Hash -ne $f[0].hashes.sha512 -or (Get-FileHash -LiteralPath $tmp -Algorithm SHA1).Hash -ne '9fa109e39629d7856a24fff7b5a995b6b93b975b'){throw 'Hash JEB divergente.'}
  $changedJeb=$true
  Remove-Item -LiteralPath $old[0].FullName
  Move-Item -LiteralPath $tmp -Destination (Join-Path $mods $jeb)
 }
 foreach($stage in @('R1-R2','R3','R4','Residual')){
  & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot "$stage\Apply.ps1") -Game $Game
  if($LASTEXITCODE -ne 0){throw "Falha na etapa $stage"}
 }
 Write-Host "STABILITY OK. Backup cumulativo: $backup" -ForegroundColor Green
}catch{
 $failure=$_
 foreach($base in @('config','defaultconfigs')){
  try{
   $dest=Join-Path $Game "$base\paxi";$source=Join-Path $backup "$base\paxi"
   $quarantine=Join-Path $backup "$base-paxi-falha"
   Move-Item -LiteralPath $dest -Destination $quarantine
   Copy-Item -LiteralPath $source -Destination (Join-Path $Game $base) -Recurse
  }catch{Write-Warning "Restauracao manual necessaria: $base. Backup $backup"}
 }
 if($changedJeb){try{$new=Join-Path $mods $jeb;if(Test-Path -LiteralPath $new){Remove-Item -LiteralPath $new};Copy-Item -LiteralPath (Join-Path $backup $old[0].Name) -Destination $old[0].FullName -Force}catch{Write-Warning "Restaurar JEB do backup $backup"}}
 throw $failure
}
