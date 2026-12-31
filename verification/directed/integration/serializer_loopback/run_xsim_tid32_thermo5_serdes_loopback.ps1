param([int]$Words=56,[int]$Seed=20260918)
$ErrorActionPreference='Stop'
$repo=(Resolve-Path ((Join-Path $PSScriptRoot "..\..\..\.."))).Path
$settings='D:\Xilinx\Vivado\2024.1\settings64.bat'
if(!(Test-Path $settings)){throw 'Vivado settings are unavailable.'}
$work=Join-Path $repo 'runs\thermo5_serdes_loopback_xsim'; New-Item -ItemType Directory -Force $work|Out-Null
$python=if($env:THERMO5_PYTHON){$env:THERMO5_PYTHON}else{'python'}
$generator=Join-Path $repo 'verification\uvm\refmodel\python\generate_thermo5_frontend_vectors.py'
& $python $generator --output-dir $work --words $Words --seed $Seed `
  --interp-mode centered_cubic --interp-taps 2 --tidsm-order 2 --step 5120 `
  --frame-start-words '1,15,36' --frame-gains '16384,14336,12288'
if($LASTEXITCODE -ne 0){throw 'Python EF2 vector generation failed.'}
$src=@('rtl\datapath\dsm_frame_gain_vector.sv','rtl\rf_interface\gt_tx_user_bridge.sv','rtl\rf_interface\gt_tx_raw64_boundary.sv','rtl\datapath\dpd\dpd_poly.v','rtl\datapath\dpd\dpd_memory_poly_core.v','rtl\datapath\dpd\dpd_memory_poly.v','rtl\datapath\dpd\dpd_vector16_memory_poly.sv','rtl\datapath\dpd\dpd_vector_elastic_buffer.sv','rtl\datapath\interpolation\dsm_interp_x2_centered_cubic_vector.sv','rtl\datapath\interpolation\dsm_interp_x2_polyphase_vector.sv','rtl\datapath\dsm\ef1\tid32_cartesian_fs4_gt_tx.sv','rtl\datapath\dsm\experimental\ef2\tid32_cartesian_ef2_fs4_gt_tx.sv','rtl\datapath\ti_duc\tid32_thermo5_fs4_multipa_tx.sv','rtl\core\tid32_thermo5_frontend_tx.sv','verification\directed\models\raw64_serializer_loopback_model.sv','verification\directed\integration\serializer_loopback\tb_tid32_thermo5_frontend_serdes_loopback.sv')|ForEach-Object{'"'+(Join-Path $repo $_)+'"'}
$src=@('rtl\datapath\dsm_frame_gain_vector.sv','rtl\rf_interface\gt_tx_user_bridge.sv','rtl\rf_interface\gt_tx_raw64_boundary.sv','rtl\datapath\dpd\dpd_poly.v','rtl\datapath\dpd\dpd_memory_poly_core.v','rtl\datapath\dpd\dpd_memory_poly.v','rtl\datapath\dpd\dpd_vector16_memory_poly.sv','rtl\datapath\dpd\dpd_vector_elastic_buffer.sv','rtl\datapath\interpolation\dsm_interp_x2_centered_cubic_vector.sv','rtl\datapath\interpolation\dsm_interp_x2_polyphase_vector.sv','rtl\datapath\dsm\ef1\tid32_ef1_prefix_gt_tx.sv','rtl\datapath\dsm\experimental\ef2\tid32_cartesian_ef2_fs4_gt_tx.sv','rtl\datapath\ti_duc\tid32_thermo5_fs4_multipa_tx.sv','rtl\core\tid32_thermo5_frontend_tx.sv','verification\directed\models\raw64_serializer_loopback_model.sv','verification\directed\integration\serializer_loopback\tb_tid32_thermo5_frontend_serdes_loopback.sv')|ForEach-Object{'"'+(Join-Path $repo $_)+'"'}
Push-Location $work
try { cmd.exe /d /c "call $settings >nul && xvlog -sv -log xvlog.log $($src -join ' ') && xelab tb_tid32_thermo5_frontend_serdes_loopback -s sim_thermo5_serdes -log xelab.log && xsim sim_thermo5_serdes -runall -log xsim.log"; if($LASTEXITCODE -ne 0){throw "Serializer loopback XSim failed: $LASTEXITCODE"} } finally {Pop-Location}
if(!(Select-String -Path "$work\xsim.log" -Pattern 'THERMO5_FOUR_PA_SERDES_LOOPBACK_PASS' -Quiet)){throw 'Serializer loopback PASS marker is missing.'}
Write-Host "Thermo5 four-PA serializer loopback XSim PASS: $work\xsim.log"
