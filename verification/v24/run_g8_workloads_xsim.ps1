param(
  [Parameter(Mandatory=$true)][string]$OutputDir,
  [Parameter(Mandatory=$true)][string]$WorkloadsDir,
  [string]$Masks = "0,1,2,4",
  [string]$VivadoRoot='D:\AMDDesignTools\2026.1\Vivado'
)
$ErrorActionPreference = 'Stop'
$WorkloadsDir = (Resolve-Path -LiteralPath $WorkloadsDir).Path
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$work = Join-Path ([IO.Path]::GetTempPath()) ('DSM_V24_G8_' + [guid]::NewGuid().ToString('N'))
$settings = Join-Path $VivadoRoot 'settings64.bat'
$top = 'tb_thermo5_asic_power'

function Read-Filelist([string]$file) {
  foreach ($line in (Get-Content (Join-Path $repo $file))) {
    if ($line -match '^\s*-f\s+(\S+)') {
      Read-Filelist $Matches[1]
    } elseif ($line -match '^\s*([^#\s]\S+)') {
      $Matches[1]
    }
  }
}

function Invoke-VivadoTool([string]$command) {
  @('@echo off', "call ""$settings"" >nul", "call $command", 'exit /b %ERRORLEVEL%') |
    Set-Content -LiteralPath 'launch.cmd' -Encoding ASCII
  & $env:ComSpec /d /c launch.cmd
}

New-Item -ItemType Directory -Path $OutputDir, $work | Out-Null
try {
  $sources = @(Read-Filelist 'filelists/ef1_asic.f') + @(
    'integration/rf_stub/thermo5_rf_serializer_model.sv',
    'asic/power/tb_thermo5_asic_power.sv'
  )
  foreach ($source in $sources) {
    Copy-Item (Join-Path $repo $source) -Destination $work
  }
  $manifest = Get-Content (Join-Path $WorkloadsDir 'workloads.json') -Raw | ConvertFrom-Json
  foreach ($scene in $manifest.workloads.PSObject.Properties) {
    Copy-Item (Join-Path $WorkloadsDir $scene.Name) -Destination $work -Recurse
  }

  Push-Location $work
  try {
    $files = ($sources | ForEach-Object { Split-Path -Leaf $_ }) -join ' '
    $defines = '--define THERMO5_POWER_PORTABLE --define THERMO5_POWER_RTL'
    Invoke-VivadoTool "xvlog -sv $defines $files > console_xvlog.log 2>&1"
    if ($LASTEXITCODE -ne 0) { throw 'xvlog failed' }

    foreach ($mode in $Masks.Split(',')) {
      if ($mode -notmatch '^[0-7]$') { throw "Invalid DPD activity mask: $mode" }
      $snapshot = "g8_mode$mode"
      Invoke-VivadoTool "xelab $top -generic_top ""DPD_ACTIVE_POWER=$mode"" -s $snapshot > console_xelab_$mode.log 2>&1"
      if ($LASTEXITCODE -ne 0) { throw "xelab failed: mode $mode" }
      foreach ($scene in $manifest.workloads.PSObject.Properties) {
        $name = $scene.Name
        $words = $scene.Value.words
        $plusargs = "-testplusarg ""WORDS=$words"" -testplusarg ""VECTORS=$name"" -testplusarg ""COEFFICIENTS=$name/coefficients.mem"" -testplusarg ""CAPTURE_LEAD=64"""
        if ($null -ne $scene.Value.second_commit_beat) {
          $plusargs += " -testplusarg ""SECOND_COMMIT_BEAT=$($scene.Value.second_commit_beat)"""
        }
        $log = "console_xsim_${mode}_$name.log"
        Invoke-VivadoTool "xsim $snapshot -runall $plusargs > $log 2>&1"
        if ($LASTEXITCODE -ne 0) { throw "xsim failed: mode $mode $name" }
        if (!(Select-String -LiteralPath $log -Pattern '^THERMO5_ASIC_PAYLOAD_PASS ' -Quiet)) {
          throw "Oracle marker missing: mode $mode $name"
        }
        if (Select-String -LiteralPath $log -Pattern '(^|\s)(Error:|Fatal:|FATAL_ERROR:)' -Quiet) {
          throw "XSim reported an error: mode $mode $name"
        }
        Write-Host "V24_G8_XSIM_PASS mode=$mode scene=$name"
      }
    }
  } finally { Pop-Location }
} finally {
  Get-ChildItem $work -Filter 'console_*.log' | Copy-Item -Destination $OutputDir
  Remove-Item -LiteralPath $work -Recurse -Force
}
