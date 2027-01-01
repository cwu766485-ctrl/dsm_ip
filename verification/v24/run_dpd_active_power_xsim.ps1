param(
  [Parameter(Mandatory=$true)][string]$OutputDir,
  [string]$WorkloadsDir = '',
  [string]$VivadoRoot='D:\AMDDesignTools\2026.1\Vivado'
)

$ErrorActionPreference = 'Stop'
if ($WorkloadsDir) { $WorkloadsDir = (Resolve-Path -LiteralPath $WorkloadsDir).Path }
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$work = Join-Path ([IO.Path]::GetTempPath()) ('DSM_V24_XSIM_' + [guid]::NewGuid().ToString('N'))
$settings = Join-Path $VivadoRoot 'settings64.bat'
$bench = if ($WorkloadsDir) { 'tb_dpd_activity' } else { 'tb_dpd_active_power' }
$sources = @(
  'rtl/datapath/dpd/dpd_poly.v',
  'rtl/datapath/dpd/dpd_memory_poly_core.v',
  'rtl/datapath/dpd/dpd_vector16_memory_poly.sv',
  "verification/v24/$bench.sv"
)
function Invoke-VivadoTool([string]$command) {
  @('@echo off', "call ""$settings"" >nul", "call $command", 'exit /b %ERRORLEVEL%') |
    Set-Content -LiteralPath 'launch.cmd' -Encoding ASCII
  & $env:ComSpec /d /c launch.cmd
}

New-Item -ItemType Directory -Path $OutputDir, $work | Out-Null
try {
  foreach ($source in $sources) {
    Copy-Item (Join-Path $repo $source) -Destination $work
  }
  Push-Location $work
  try {
    $files = ($sources | ForEach-Object { Split-Path -Leaf $_ }) -join ' '
    Invoke-VivadoTool "xvlog -sv $files > console_xvlog.log 2>&1"
    if ($LASTEXITCODE -ne 0) { throw 'xvlog failed' }
    Invoke-VivadoTool "xelab $bench -s $bench > console_xelab.log 2>&1"
    if ($LASTEXITCODE -ne 0) { throw 'xelab failed' }
    $scenes = if ($WorkloadsDir) { @('identity', 'sparse', 'dense', 'high_papr') } else { @('differential') }
    if ($WorkloadsDir) {
      Copy-Item (Join-Path $WorkloadsDir 'dpd_block') -Destination $work -Recurse
    }
    $sceneInputs = @{
      identity = 'identity_256qam'
      sparse = 'sparse_256qam'
      dense = 'nonidentity_256qam'
      high_papr = 'nonidentity_high_papr'
    }
    foreach ($scene in $scenes) {
      $log = "console_xsim_$scene.log"
      $plusargs = ''
      $marker = '^V24_DPD_ACTIVE_POWER_PASS$'
      if ($WorkloadsDir) {
        $coeff = "coefficients_$scene.mem"
        Copy-Item (Join-Path $WorkloadsDir "$($sceneInputs[$scene])/coefficients.mem") -Destination $coeff
        $plusargs = "-testplusarg ""VECTORS=dpd_block"" -testplusarg ""COEFFICIENTS=$coeff"" -testplusarg ""SCENE=$scene"""
        $marker = "^V24_ACTIVITY_PASS scene=$scene$"
      }
      Invoke-VivadoTool "xsim $bench -runall $plusargs > $log 2>&1"
      if ($LASTEXITCODE -ne 0) { throw "xsim failed: $scene" }
      if (!(Select-String -LiteralPath $log -Pattern $marker -Quiet)) {
        throw "PASS marker missing: $scene"
      }
      if (Select-String -LiteralPath $log -Pattern '(^|\s)(Error:|Fatal:|FATAL_ERROR:)' -Quiet) {
        throw "XSim reported an error: $scene"
      }
      Select-String -LiteralPath $log -Pattern $marker | ForEach-Object { Write-Host $_.Line }
    }
  } finally { Pop-Location }
} finally {
  Get-ChildItem $work -Filter 'console_*.log' | Copy-Item -Destination $OutputDir
  Remove-Item -LiteralPath $work -Recurse -Force
}
