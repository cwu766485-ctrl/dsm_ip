param(
    [Parameter(Mandatory)][ValidateSet('ef1','mash11')][string]$Sku,
    [Parameter(Mandatory)][ValidateSet('sim','socsim','bd','build')][string]$Action,
    [Parameter(Mandatory)][string]$Output,
    [string]$BoardDesign,
    [string]$Vivado = 'D:/AMDDesignTools/2026.1/Vivado/bin/vivado.bat',
    [string]$Python = 'python'
)
$ErrorActionPreference = 'Stop'
if (Test-Path -LiteralPath $Output) { throw 'Use a fresh Gate 2 output directory.' }
if ($Action -ne 'sim' -and -not (Test-Path -LiteralPath $BoardDesign -PathType Leaf)) {
    throw 'Pass the local vendor memory-test design_1.bd through -BoardDesign.'
}
$out = (New-Item -ItemType Directory -Path $Output).FullName
Set-Content -Encoding ascii -LiteralPath (Join-Path $out 'profile.tsv') -Value "$Sku half generic"
& $Python (Join-Path $PSScriptRoot '../gate1a/golden.py') $Sku $out
if ($LASTEXITCODE -ne 0) { throw 'Oracle generation failed.' }
if ($Action -ne 'sim') {
    & $Python (Join-Path $PSScriptRoot 'board_preset.py') $BoardDesign (Join-Path $out 'board_preset.tcl')
    if ($LASTEXITCODE -ne 0) { throw 'Board preset extraction failed.' }
}
Push-Location -LiteralPath $out
try {
    & $Vivado -mode batch -nojournal -log vivado.log -source (Join-Path $PSScriptRoot 'project.tcl') -tclargs $Sku $Action $out
    if ($LASTEXITCODE -ne 0) { throw "Gate 2 Vivado run failed in $out." }
    if ($Action -in 'sim','socsim') {
        $sim = Join-Path $out 'project/gate2.sim/sim_1/behav/xsim'
        $log = Join-Path $sim 'simulate.log'
        $marker = if ($Action -eq 'sim') { 'GATE2_BFM_PASS' } else { 'GATE2_PS_VIP_PASS' }
        if ((Select-String -LiteralPath $log -Pattern '^(Error|Fatal|FATAL_ERROR):' -Quiet) -or
            -not (Select-String -LiteralPath $log -SimpleMatch $marker -Quiet)) {
            throw "Gate 2 protocol simulation failed. See $log."
        }
        & $Python (Join-Path $PSScriptRoot 'compare.py') $Sku $out (Join-Path $sim 'soc_capture.csv') $Action |
            Tee-Object -FilePath golden_compare.log
        if ($LASTEXITCODE -ne 0) { throw 'Gate 2 PA comparison failed.' }
    }
} finally { Pop-Location }
