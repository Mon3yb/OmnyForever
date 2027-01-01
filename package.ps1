# Builds the release ZIP locally, the way the packager does on a v* tag
# (.pkgmeta): the Core and every Module as its own AddOn folder, without
# tests, docs, Markdown, dot files and scripts; LICENSE and CHANGELOG.md go
# into the Core folder. Then checks the ZIP holds nothing else.
#   powershell -ExecutionPolicy Bypass -File package.ps1 [-Version v0.9.0-beta1]
param(
  [string]$Version = "dev",
  [string]$Out = (Join-Path $PSScriptRoot ".release")
)
$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
$skipDirs = @("tests", "docs")
$stage = Join-Path $Out "stage"
$zip = Join-Path $Out "OmnyForever-$Version.zip"

if (Test-Path $stage) { Remove-Item -Recurse -Force $stage }
if (Test-Path $zip) { Remove-Item -Force $zip }
New-Item -ItemType Directory -Force $stage | Out-Null

# The Core and every Module: each folder of the repo that holds a <folder>.toc.
$folders = Get-ChildItem -Directory $root | Where-Object { Test-Path (Join-Path $_.FullName "$($_.Name).toc") } |
  ForEach-Object { $_.Name }
foreach ($addon in $folders) {
  $src = Join-Path $root $addon
  $target = Join-Path $stage $addon
  New-Item -ItemType Directory -Force $target | Out-Null
  foreach ($item in Get-ChildItem $src) {
    if ($item.Name.StartsWith(".")) { continue }
    if ($item.PSIsContainer) {
      if ($skipDirs -contains $item.Name) { continue }
      Copy-Item -Recurse $item.FullName (Join-Path $target $item.Name)
    } elseif ($item.Extension -eq ".toc" -or $item.Extension -eq ".lua") {
      Copy-Item $item.FullName $target
    }
  }
}
foreach ($extra in "LICENSE", "CHANGELOG.md") {
  $path = Join-Path $root $extra
  if (Test-Path $path) { Copy-Item $path (Join-Path $stage "OmnyForever") }
}

# The check: only .lua, .toc and .xml (plus the two extras, the icon in the Core, Arcade's shapes and NeedyGreedy's
# Roll effects), every
# folder at the top has its TOC, and every file a TOC lists is there.
$problems = @()
$allowed = @("OmnyForever\LICENSE", "OmnyForever\CHANGELOG.md", "OmnyForever\Media\Icon.tga")
$allowed += "Circle", "Ring", "RingThin", "RingDash", "Arrow", "Poster_shove", "Poster_boom", "Poster_hockey",
  "Poster_tictactoe", "Poster_cards", "Poster_solitaire", "Skyline", "Suit_heart", "Suit_diamond", "Suit_spade", "Suit_club",
  "Crown", "CardBack", "Eye", "Sun", "Flag", "Gear", "Check", "Grip",
  "Poster_murlocs", "Poster_demon", "Poster_spider", "Poster_daily", "Card_fire", "Card_frost", "Card_nature", "Card_arcane",
  "Card_sap", "Card_fear", "Card_way", "Card_sheep", "Card_murloc", "Card_asleep", "Card_shout",
  "Act_draw", "Act_again", "Act_grab", "Act_end", "Act_empty", "Act_door", "Act_clock", "Act_shuffle", "Act_swap", "Act_cup",
  "Cross", "Nought", "Hole", "Stone", "StoneRing", "Glyph_five", "Glyph_tictactoe", "Glyph_zeppelins", "Poster_five", "Poster_zeppelins", "Poster_hooligans",
  "Icon_beer", "Icon_cat", "Icon_five", "Icon_golf", "Icon_hourglass", "Icon_star", "Murlocs", "Cove", "MurlocTable", "MurlocThings",
  "MurlocLight1", "MurlocLight2", "MurlocLight3", "MurlocLight4", "MurlocLight5", "MurlocLight6" |
  ForEach-Object { "OmnyForever_Arcade\Media\$_.tga" }
$allowed += "body", "flame", "glow", "smoke", "coin", "spark", "happy", "gasp", "sad", "flat", "squint", "shock" |
  ForEach-Object { "OmnyForever_NeedyGreedy\Media\$_.tga" }
$allowed += "win", "luck", "close", "tie", "one" | ForEach-Object { "OmnyForever_NeedyGreedy\Media\$_.ogg" }
foreach ($file in Get-ChildItem -Recurse -File $stage) {
  $rel = $file.FullName.Substring($stage.Length + 1)
  if ($file.Extension -ne ".lua" -and $file.Extension -ne ".toc" -and $file.Extension -ne ".xml" -and $allowed -notcontains $rel) {
    $problems += "unexpected file: $rel"
  }
}
foreach ($dir in Get-ChildItem -Directory $stage) {
  $toc = Join-Path $dir.FullName "$($dir.Name).toc"
  if (-not (Test-Path $toc)) { $problems += "no TOC: $($dir.Name)"; continue }
  foreach ($line in Get-Content $toc) {
    $line = $line.Trim()
    if ($line -eq "" -or $line.StartsWith("#")) { continue }
    if (-not (Test-Path (Join-Path $dir.FullName $line))) { $problems += "$($dir.Name): listed file missing: $line" }
  }
}
if ($problems.Count -gt 0) {
  $problems | ForEach-Object { Write-Host $_ -ForegroundColor Red }
  exit 1
}

Compress-Archive -Path (Join-Path $stage "*") -DestinationPath $zip
$files = (Get-ChildItem -Recurse -File $stage).Count
Remove-Item -Recurse -Force $stage
Write-Host "$zip ($($folders.Count) AddOn folders, $files files)" -ForegroundColor Green
