# Runs every test of the Omny Forever repo: the TOC check and the What's New check, then the pure tests
# (tests/run.lua) and the smoke test (tests/smoke.lua) of the Core and of each
# Module (every folder holding a <folder>.toc). Exit code 1 if anything failed.
#   powershell -ExecutionPolicy Bypass -File test.ps1
param(
  [string]$LuaJIT = (Get-Command luajit -ErrorAction SilentlyContinue).Source
)
$root = $PSScriptRoot
if (-not $LuaJIT -or -not (Test-Path $LuaJIT)) { Write-Host "LuaJIT not found: '$LuaJIT' (put luajit on the PATH or pass -LuaJIT <path>)" -ForegroundColor Red; exit 1 }
$failed = @()

function Invoke-Lua([string]$dir, [string]$script) {
  Write-Host ""
  Write-Host "== $dir/$script" -ForegroundColor Cyan
  Push-Location (Join-Path $root $dir)
  try { & $LuaJIT $script } finally { Pop-Location }
  if ($LASTEXITCODE -ne 0) { $script:failed += "$dir/$script" }
}

Invoke-Lua "." "tests/tocs.lua"
Invoke-Lua "." "tests/news.lua"
$folders = Get-ChildItem -Directory $root | Where-Object { Test-Path (Join-Path $_.FullName "$($_.Name).toc") }
foreach ($addon in $folders) {
  Invoke-Lua $addon.Name "tests/run.lua"
  if ($addon.Name -eq "OmnyForever") {
    Invoke-Lua $addon.Name "tests/smoke.lua"
  } else {
    # Runs the module's smoke test first, then exercises the populated page.
    Invoke-Lua $addon.Name "../tests/module_resize.lua"
  }
  # A Module that also runs on Retail: the same client stub as Retail answers.
  if (Test-Path (Join-Path $addon.FullName "tests/retail.lua")) { Invoke-Lua $addon.Name "tests/retail.lua" }
}

Write-Host ""
if ($failed.Count -eq 0) {
  Write-Host "All tests passed." -ForegroundColor Green
  exit 0
}
Write-Host ("FAILED: " + ($failed -join ", ")) -ForegroundColor Red
exit 1
