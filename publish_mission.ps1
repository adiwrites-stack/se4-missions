# Publishes one mission: zips missions\<id>\, attaches the zip to a release named <id>-<version>,
# and adds or updates its entry in index.json, then commits and pushes.
#
#   .\publish_mission.ps1 on_the_double
#
# Raise "version" in the mission's mission.json before publishing a change: a version that is
# already released is refused. Needs the GitHub CLI (gh), signed in.
param([Parameter(Mandatory = $true)][string]$Id)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
Add-Type -AssemblyName System.IO.Compression

$repo = 'adiwrites-stack/se4-missions'
$root = $PSScriptRoot
$folder = Join-Path $root "missions\$Id"

if ($Id -notmatch '^[a-z0-9_]{1,40}$') { throw "The id must be lower-case letters, digits and _." }
if (-not (Test-Path (Join-Path $folder 'mission.json'))) { throw "No missions\$Id\mission.json." }

$mission = Get-Content (Join-Path $folder 'mission.json') -Raw | ConvertFrom-Json
if ($mission.id -ne $Id) { throw "mission.json says id '$($mission.id)', not '$Id'." }
$version = [int]$mission.version
if ($version -lt 1) { throw "mission.json needs a version from 1." }

# The same rules the pack checks: only .json files, plain names, at most 4 levels.
$files = Get-ChildItem $folder -Recurse -File
foreach ($f in $files) {
  $rel = $f.FullName.Substring($folder.Length + 1).Replace('\', '/')
  if ($rel -notmatch '^[A-Za-z0-9_\-]+(\.[A-Za-z0-9_\-]+)*(/[A-Za-z0-9_\-]+(\.[A-Za-z0-9_\-]+)*)*$') { throw "Name not allowed: $rel" }
  if (-not $rel.EndsWith('.json')) { throw "Only .json files go in a mission: $rel" }
  if ($rel.Split('/').Count -gt 4) { throw "Nested too deep: $rel" }
  try { Get-Content $f.FullName -Raw | ConvertFrom-Json | Out-Null } catch { throw "Not valid JSON: $rel" }
}

$tag = "$Id-$version"
gh release view $tag --repo $repo *> $null
if ($LASTEXITCODE -eq 0) { throw "Release $tag already exists. Raise the version in mission.json first." }

# The zip, with forward-slash names at its top.
$out = Join-Path ([IO.Path]::GetTempPath()) "se4-missions-publish"
New-Item -ItemType Directory -Force $out | Out-Null
$zipPath = Join-Path $out "$tag.zip"
if (Test-Path $zipPath) { Remove-Item $zipPath }
$stream = [IO.File]::Open($zipPath, 'CreateNew')
$zip = New-Object IO.Compression.ZipArchive($stream, [IO.Compression.ZipArchiveMode]::Create)
foreach ($f in $files | Sort-Object FullName) {
  $rel = $f.FullName.Substring($folder.Length + 1).Replace('\', '/')
  $entry = $zip.CreateEntry($rel, [IO.Compression.CompressionLevel]::Optimal)
  $w = $entry.Open(); $bytes = [IO.File]::ReadAllBytes($f.FullName); $w.Write($bytes, 0, $bytes.Length); $w.Close()
}
$zip.Dispose(); $stream.Dispose()

$size = (Get-Item $zipPath).Length
$sha = (Get-FileHash $zipPath -Algorithm SHA256).Hash.ToLower()
$title = if ($mission.PSObject.Properties.Name -contains 'title') { "$($mission.title) $version" } else { $tag }

gh release create $tag $zipPath --repo $repo --title $title --notes "Mission $Id, version $version. Added by the Quality of Life pack; no need to download it by hand."
if ($LASTEXITCODE -ne 0) { throw "gh release create failed." }

# index.json: this mission's entry replaced or added, the others kept, sorted by id.
$indexPath = Join-Path $root 'index.json'
$list = @()
if (Test-Path $indexPath) { $list = @((Get-Content $indexPath -Raw | ConvertFrom-Json).missions | Where-Object { $_.id -ne $Id }) }
$list += [pscustomobject][ordered]@{
  id = $Id; version = $version
  url = "https://github.com/$repo/releases/download/$tag/$tag.zip"
  sha256 = $sha; size = $size
}
$index = [ordered]@{ format = 1; missions = @($list | Sort-Object id) }
($index | ConvertTo-Json -Depth 5) + "`n" | Set-Content $indexPath -NoNewline -Encoding utf8NoBOM

git -C $root add -- "missions/$Id" index.json
git -C $root commit -m "Publish $tag" | Out-Null
git -C $root push
Write-Host "Published $tag ($size bytes, sha256 $sha)."
