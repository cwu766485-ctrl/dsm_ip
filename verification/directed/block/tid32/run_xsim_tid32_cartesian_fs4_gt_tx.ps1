param([int]$Vectors = 128, [int]$Seed = 20260915)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path ((Join-Path $PSScriptRoot "..\..\..\.."))).Path
$settings = 'D:\Xilinx\Vivado\2024.1\settings64.bat'
if (!(Test-Path $settings)) { throw 'Vivado settings are unavailable.' }
$work = Join-Path $repo 'runs\tid32_cartesian_fs4_gt_tx_xsim'
New-Item -Force -ItemType Directory $work | Out-Null
$quoted = $work.Replace("'", "''")
& 'D:\MATLAB\R2025a\bin\matlab.exe' -batch "addpath(genpath('$($repo.Replace('\','/'))/models/tx_bandpass_if')); gen_tid32_cartesian_bittrue_vectors('$($quoted.Replace('\','/'))',$Vectors,$Seed);"
if ($LASTEXITCODE -ne 0) { throw 'TID32 MATLAB vector generation failed.' }
$sources = @(
  (Join-Path $repo 'rtl\rf_interface\gt_tx_user_bridge.sv'),
  (Join-Path $repo 'rtl\rf_interface\gt_tx_raw64_boundary.sv'),
  (Join-Path $repo 'rtl\datapath\dsm\ef1\tid32_cartesian_fs4_gt_tx.sv'),
  (Join-Path $repo 'verification\directed\block\tid32\tb\tb_tid32_cartesian_fs4_gt_tx_bittrue.sv')
)
Push-Location $work
try {
  $sourceArgs = ($sources | ForEach-Object { '"' + $_ + '"' }) -join ' '
  $batch = "call `"$settings`" >nul && xvlog -sv $sourceArgs > console_xvlog.log 2>&1 && xelab tb_tid32_cartesian_fs4_gt_tx_bittrue -s sim_tid32 > console_xelab.log 2>&1 && xsim sim_tid32 -runall > console_xsim.log 2>&1"
  cmd.exe /d /c $batch
  if ($LASTEXITCODE -ne 0) { throw "TID32 XSim failed: $LASTEXITCODE" }
} finally { Pop-Location }
if (!(Select-String -Path "$work\console_xsim.log" -Pattern 'TID32_CARTESIAN_FS4_GT_TX_BITTRUE_PASS' -Quiet)) { throw 'TID32 PASS marker is missing.' }
Write-Host "TID32 Cartesian Fs/4 GT XSim PASS: $work\console_xsim.log"
