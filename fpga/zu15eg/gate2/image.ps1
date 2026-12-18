param(
    [Parameter(Mandatory)][ValidateSet('bit','xsa')][string]$Phase,
    [Parameter(Mandatory)][string]$Output,
    [Parameter(Mandatory)][string]$Simulation,
    [Parameter(Mandatory)][string]$Vip,
    [string]$Vivado = 'D:/AMDDesignTools/2026.1/Vivado/bin/vivado.bat',
    [string]$Python = 'python'
)
$ErrorActionPreference = 'Stop'
$out = (Resolve-Path -LiteralPath $Output).Path
& $Python (Join-Path $PSScriptRoot 'qualify.py') $out $Simulation $Vip
if ($LASTEXITCODE -ne 0) { throw 'Gate 2 qualification failed.' }
if ($Phase -eq 'xsa') {
    $bit = Join-Path $out 'project/gate2.runs/impl_1/thermo5_gate2_top.bit'
    $log = Join-Path $out 'image-bit.log'
    if (-not (Test-Path -LiteralPath $bit) -or
        -not (Select-String -LiteralPath $log -SimpleMatch 'Bitgen Completed Successfully' -Quiet) -or
        (Select-String -LiteralPath $log -Pattern '^ERROR:' -Quiet)) {
        throw 'The implementation bitstream lacks successful generation evidence.'
    }
}
Push-Location -LiteralPath $out
try {
    & $Vivado -mode batch -nojournal -log "image-$Phase.log" -source (Join-Path $PSScriptRoot 'image.tcl') -tclargs $out $Phase
    if ($LASTEXITCODE -ne 0) { throw "Vivado image phase $Phase failed." }
} finally { Pop-Location }
