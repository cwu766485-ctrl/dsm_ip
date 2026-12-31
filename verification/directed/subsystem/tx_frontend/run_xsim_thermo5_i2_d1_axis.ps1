param([switch]$StressPaReady,[switch]$XpmFifo,[switch]$ProbeInterp1EmptyBlocked,[switch]$AxilControl,[switch]$CenteredCubic,[ValidateSet(1,2)][int]$TidOrder=1,[ValidateSet(5120,7168)][int]$Step=7168,[int]$Seed=1,[int]$Words=56,[string]$VectorDir='',[string]$VivadoRoot='D:\AMDDesignTools\2026.1\Vivado')
$ErrorActionPreference='Stop'
$repo=(Resolve-Path (Join-Path $PSScriptRoot '..\..\..\..')).Path
$impl=if($XpmFifo){'xpm'}else{'generic'}
$mode=if($AxilControl){'axil'}else{'parallel'}
$interp=if($CenteredCubic){'centered'}else{'causal'}
$work=Join-Path $repo "runs\uvm_thermo5_i2_d1\axis_xsim_${mode}_${impl}_${interp}_ef${TidOrder}_seed${Seed}_words$Words"
$vectors=if($VectorDir -eq ''){Join-Path $repo 'runs\uvm_thermo5_i2_d1\vectors'}else{[System.IO.Path]::GetFullPath($VectorDir)}
if($Words -ne 56 -and $Words -ne 1008){throw 'Supported Words values are 56 and 1008.'}
if (!(Test-Path -LiteralPath (Join-Path $vectors 'tid32_thermo5_frontend_pa3.mem'))) {
  throw 'Run verification/uvm/sim/generate_thermo5_sku_vectors.ps1 first.'
}
New-Item -ItemType Directory -Force -Path $work | Out-Null
$settings=Join-Path $VivadoRoot 'settings64.bat'
if (!(Test-Path -LiteralPath $settings)) { throw 'Vivado settings unavailable.' }
$relative=@(
  'rtl/common/reset/dsm_reset_sync.sv','rtl/control/dsm_frame_power_ctrl.sv',
  'rtl/common/fifo/dsm_async_fifo.sv','rtl/top/fpga/dsm_xpm_async_fifo.sv',
  'rtl/datapath/gearbox/dsm_axis14_to_core8_cdc.sv',
  'rtl/datapath/dsm_frame_gain_vector.sv',
  'rtl/rf_interface/gt_tx_user_bridge.sv','rtl/rf_interface/gt_tx_raw64_boundary.sv',
  'rtl/datapath/dpd/dpd_poly.v','rtl/datapath/dpd/dpd_memory_poly_core.v','rtl/datapath/dpd/dpd_memory_poly.v',
  'rtl/datapath/dpd/dpd_vector16_memory_poly.sv','rtl/datapath/dpd/dpd_vector_elastic_buffer.sv',
  'rtl/datapath/interpolation/dsm_interp_x2_centered_cubic_vector.sv',
  'rtl/datapath/interpolation/dsm_interp_x2_polyphase_vector.sv',
  'rtl/datapath/dsm/ef1/tid32_cartesian_fs4_gt_tx.sv',
  'rtl/datapath/dsm/ef1/tid32_ef1_prefix_gt_tx.sv',
  'rtl/datapath/dsm/experimental/ef2/tid32_cartesian_ef2_fs4_gt_tx.sv',
  'rtl/datapath/ti_duc/tid32_thermo5_fs4_multipa_tx.sv',
  'rtl/core/tid32_thermo5_frontend_tx.sv',
  'rtl/interface/axis/tid32_thermo5_axis_frontend_tx.sv',
  'verification/directed/subsystem/tx_frontend/tb/tb_thermo5_i2_d1_axis_bittrue.sv'
)
$vendor=@()
$define=''
if($CenteredCubic){$define+=' --define=THERMO5_CENTERED_CUBIC'}
if($TidOrder -eq 2){$define+=' --define=THERMO5_TIDSM_ORDER_2'}
if($Step -eq 5120){$define+=' --define=THERMO5_STEP_5120'}
if($Words -eq 1008){$define='-d THERMO5_LONG_1008'}
if($AxilControl){
  $define+=' -d THERMO5_AXIL_CONTROL'
  $relative=@($relative | Where-Object { $_ -ne 'verification/directed/subsystem/tx_frontend/tb/tb_thermo5_i2_d1_axis_bittrue.sv' })
  $relative+=@('rtl/interface/axi_lite/thermo5_dpd_axi_lite_cfg.sv',
               'rtl/core/tid32_thermo5_axi_lite_axis_frontend_tx.sv',
               'verification/directed/subsystem/tx_frontend/tb/tb_thermo5_i2_d1_axis_bittrue.sv')
}
if($XpmFifo){
  $vendor=@(
    (Join-Path $VivadoRoot 'data\verilog\src\glbl.v'),
    (Join-Path $VivadoRoot 'data\ip\xpm\xpm_cdc\hdl\xpm_cdc.sv'),
    (Join-Path $VivadoRoot 'data\ip\xpm\xpm_memory\hdl\xpm_memory.sv'),
    (Join-Path $VivadoRoot 'data\ip\xpm\xpm_fifo\hdl\xpm_fifo.sv')
  )
  foreach($path in $vendor){if(!(Test-Path -LiteralPath $path)){throw "Missing vendor XPM model: $path"}}
  $define+=' --define=THERMO5_XPM_FIFO'
}
$source=(($vendor + ($relative | ForEach-Object { Join-Path $repo $_ })) | ForEach-Object { '"'+$_+'"' }) -join ' '
Push-Location $work
try {
  cmd.exe /d /c "call $settings >nul && xvlog -sv $define $source > console_xvlog.log 2>&1"
  if ($LASTEXITCODE -ne 0) { throw "xvlog failed: $work\console_xvlog.log" }
  $tops=if($XpmFifo){'tb_thermo5_i2_d1_axis_bittrue glbl'}else{'tb_thermo5_i2_d1_axis_bittrue'}
  cmd.exe /d /c "call $settings >nul && xelab $tops -s sim_thermo5_i2_d1_axis > console_xelab.log 2>&1"
  if ($LASTEXITCODE -ne 0) { throw "xelab failed: $work\console_xelab.log" }
  Copy-Item -Path (Join-Path $vectors '*.mem') -Destination $work
  $plusargs=@()
  if($StressPaReady){$plusargs+='-testplusarg STRESS_PA_READY'}
  if($ProbeInterp1EmptyBlocked){$plusargs+='-testplusarg INTERP1_GAP_STALL'}
  $plusarg=$plusargs -join ' '
  cmd.exe /d /c "call $settings >nul && xsim sim_thermo5_i2_d1_axis -runall -sv_seed $Seed $plusarg > console_xsim.log 2>&1"
  if ($LASTEXITCODE -ne 0) { throw "xsim failed: $work\console_xsim.log" }
} finally { Pop-Location }
if($AxilControl){$passMarker='THERMO5_AXIL_CONFIG_BITTRUE_PASS'}else{$passMarker='THERMO5_I2_D1_AXIS_BITTRUE_PASS'}
if (!(Select-String -LiteralPath (Join-Path $work 'console_xsim.log') -Pattern $passMarker -Quiet)) {
  throw "Full-chain PASS marker missing: $work\console_xsim.log"
}
if (Select-String -LiteralPath (Join-Path $work 'console_xsim.log') -Pattern '(^|\s)(Error:|Fatal:|FATAL_ERROR:)' -Quiet) {
  throw "XSim reported an error despite the PASS marker: $work\console_xsim.log"
}
Write-Host "$passMarker log=$work\console_xsim.log"
