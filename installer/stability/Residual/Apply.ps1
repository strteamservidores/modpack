param([Parameter(Mandatory=$true)][string]$Game)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression,System.IO.Compression.FileSystem
$mc = [IO.Path]::GetFullPath($Game)
if (!(Test-Path -LiteralPath (Join-Path $mc 'mods') -PathType Container)) { throw 'Instancia nao encontrada.' }
if (@(Get-Process -Name java,javaw -ErrorAction SilentlyContinue).Count) { throw 'Feche o Minecraft e outros processos Java.' }
$m = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'manifest.json') -Raw | ConvertFrom-Json
if ($m.pack -ne 'zzzz_AdventurePlus_Stability_Residual.zip' -or $m.count -ne 7 -or @($m.entries).Count -ne 13 -or @($m.targets).Count -ne 7) { throw 'Manifesto invalido.' }
$src = Join-Path $PSScriptRoot $m.pack
if ((Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash -ne $m.sha256) { throw 'SHA256 do pacote divergente.' }
$hash = [System.Security.Cryptography.SHA256]::Create()
try {
 foreach ($group in @($m.entries | Group-Object archive)) {
  if ($group.Name -notmatch '^mods\\[^\\/]+\.jar$') { throw 'Caminho de origem invalido.' }
  $path = Join-Path $mc $group.Name
  $archive = [System.IO.Compression.ZipFile]::OpenRead($path)
  try {
   foreach ($r in $group.Group) {
    $entry = $archive.GetEntry($r.entry)
    if ($null -eq $entry) { throw "Recurso ausente: $($r.entry)" }
    $stream = $entry.Open()
    try { $actual = [BitConverter]::ToString($hash.ComputeHash($stream)).Replace('-','') } finally { $stream.Dispose() }
    if ($actual -ne $r.sha256) { throw "Origem alterada: $($group.Name) / $($r.entry)" }
   }
  } finally { $archive.Dispose() }
 }
} finally { $hash.Dispose() }
# Stop if another archive contributes to the same tags. Replacing a tag without
# knowing all contributions could remove valid entries from other mods.
$known = @{}
foreach ($r in $m.entries) { $known[($r.archive + '|' + $r.entry)] = $r.sha256 }
$archives = @(Get-ChildItem -LiteralPath (Join-Path $mc 'mods') -File -Filter '*.jar')
foreach ($base in @('config','defaultconfigs')) {
 $dp = Join-Path $mc "$base\paxi\datapacks"
 $archives += @(Get-ChildItem -LiteralPath $dp -File -Filter '*.zip')
 foreach ($folder in @(Get-ChildItem -LiteralPath $dp -Directory)) {
  foreach ($target in $m.targets) {
   if (Test-Path -LiteralPath (Join-Path $folder.FullName $target)) { throw "Tag em datapack de pasta nao auditado: $($folder.Name) / $target" }
  }
 }
}
foreach ($a in $archives) {
 if ($a.Name -ceq $m.pack -and (Get-FileHash -LiteralPath $a.FullName -Algorithm SHA256).Hash -eq $m.sha256) { continue }
 $rel = $a.FullName.Substring($mc.Length + 1)
 $zip = [IO.Compression.ZipFile]::OpenRead($a.FullName)
 try {
  foreach ($target in $m.targets) {
   if ($null -ne $zip.GetEntry($target) -and !$known.ContainsKey(($rel + '|' + $target))) { throw "Contribuicao nao auditada: $rel / $target. Nenhuma alteracao aplicada." }
  }
 } finally { $zip.Dispose() }
}
Write-Host 'Origens, pacote e contribuicoes diretas validados.' -ForegroundColor Green
foreach ($base in @('config','defaultconfigs')) {
 $r3 = Join-Path $mc "$base\paxi\datapacks\zz_AdventurePlus_Stability_Recipes_R3.zip"
 if (!(Test-Path -LiteralPath $r3 -PathType Leaf)) { throw "R3 ausente: $r3" }
 $r4 = Join-Path $mc "$base\paxi\datapacks\zzz_AdventurePlus_Stability_R4.zip"
 if (!(Test-Path -LiteralPath $r4 -PathType Leaf)) { throw "R4 ausente: $r4" }
}
$plans = @()
foreach ($base in @('config','defaultconfigs')) {
 $paxi = Join-Path $mc "$base\paxi"
 $dir = Join-Path $paxi 'datapacks'
 if (!(Test-Path -LiteralPath $dir -PathType Container)) { throw "Pasta ausente: $dir" }
 $dest = Join-Path $dir $m.pack
 if (Test-Path -LiteralPath $dest) {
  if ((Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash -ne $m.sha256) { throw "Ja existe um pacote diferente: $dest" }
 } else { $plans += [pscustomobject]@{Dest=$dest;Source=$src;Text=$null;Existed=$false;Rel="$base\paxi\datapacks\$($m.pack)"} }
 $order = Join-Path $paxi 'datapack_load_order.json'
 $exists = Test-Path -LiteralPath $order
 # Paxi 4.0 uses a JSON object with a loadOrder array.
 $doc = [pscustomobject]@{loadOrder=@()}
 if ($exists) {
  $raw = Get-Content -LiteralPath $order -Raw
  $doc = ConvertFrom-Json -InputObject $raw -ErrorAction Stop
  if ($doc -isnot [pscustomobject]) { throw "Formato de ordem Paxi inesperado: $order" }
  $property = $doc.PSObject.Properties['loadOrder']
  if ($null -eq $property -or $property.Value -isnot [System.Array]) { throw "Campo loadOrder ausente ou invalido: $order" }
 }
 $items = @($doc.loadOrder)
 if (@($items | Where-Object { $_ -isnot [string] -or [string]::IsNullOrWhiteSpace($_) }).Count -gt 0) { throw "Ordem Paxi invalida: $order" }
 if ($items.Count -eq 0 -or $items[-1] -cne $m.pack -or @($items | Where-Object { $_ -eq $m.pack }).Count -ne 1) {
  $next = @($items | Where-Object { $_ -ne $m.pack }) + @([string]$m.pack)
  $doc.loadOrder = [object[]]$next
  $json = ConvertTo-Json -InputObject $doc -Depth 32
  $check = ConvertFrom-Json -InputObject $json -ErrorAction Stop
  if ($check.loadOrder -isnot [System.Array] -or @($check.loadOrder).Count -ne $next.Count -or $check.loadOrder[-1] -cne $m.pack) { throw "Falha na serializacao de loadOrder: $order" }
  for ($i = 0; $i -lt $next.Count; $i++) {
   if ($check.loadOrder[$i] -cne $next[$i]) { throw "Ordem Paxi alterada inesperadamente: $order" }
  }
  $plans += [pscustomobject]@{Dest=$order;Source=$null;Text=$json;Existed=$exists;Rel="$base\paxi\datapack_load_order.json"}
 }
 Write-Host "Ordem Paxi validada: $base (loadOrder)."
}
if ($plans.Count -eq 0) { Write-Host 'Residual ja instalado.' -ForegroundColor Green; return }
$backup = Join-Path (Split-Path -Parent $mc) ('Backup-Stability-Residual-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
New-Item -ItemType Directory -Path $backup | Out-Null
foreach ($p in $plans) {
 if ($p.Existed) {
  $b = Join-Path $backup $p.Rel
  New-Item -ItemType Directory -Path (Split-Path -Parent $b) -Force | Out-Null
  Copy-Item -LiteralPath $p.Dest -Destination $b
 }
}
$journal = @($plans | Select-Object Rel,Existed)
[IO.File]::WriteAllText((Join-Path $backup 'restauracao.json'),(ConvertTo-Json -InputObject $journal -Depth 4),[Text.UTF8Encoding]::new($false))
$done = @()
try {
 foreach ($p in $plans) {
  $done += $p
  if ($p.Source) { Copy-Item -LiteralPath $p.Source -Destination $p.Dest } else { [IO.File]::WriteAllText($p.Dest,$p.Text,[Text.UTF8Encoding]::new($false)) }
  Write-Host "Aplicado: $($p.Rel)"
 }
} catch {
 foreach ($p in $done) {
  if ($p.Existed) { Copy-Item -LiteralPath (Join-Path $backup $p.Rel) -Destination $p.Dest -Force } elseif (Test-Path -LiteralPath $p.Dest) { Remove-Item -LiteralPath $p.Dest -Force }
 }
 throw
}
Write-Host "Residual instalado: $($m.count) tags tratadas. Backup: $backup" -ForegroundColor Green
Write-Host 'Teste apenas no fixes world. Nenhum JAR foi alterado.'
