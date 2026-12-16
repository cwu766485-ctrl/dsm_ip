param(
    [Parameter(Mandatory)][string]$Output,
    [Parameter(Mandatory)][string]$Simulation,
    [string]$Vivado = 'D:/AMDDesignTools/2026.1/Vivado/bin/vivado.bat',
    [string]$Python = 'python'
)
$ErrorActionPreference = 'Stop'
$out = (Resolve-Path -LiteralPath $Output).Path
$sim = (Resolve-Path -LiteralPath $Simulation).Path
$passingCases = Select-String -LiteralPath (Join-Path $sim 'golden_compare.log') -Pattern '^GATE1A_GOLDEN_PASS'
if (@($passingCases).Count -ne 6 -or
    -not (Select-String -LiteralPath (Join-Path $sim 'vivado.log') -SimpleMatch 'GATE1A_PROTOCOL_PASS' -Quiet)) {
    throw 'The profile needs passing simulation and golden evidence.'
}
$buildConfig = Get-Content -Raw -LiteralPath (Join-Path $out 'profile.tsv')
$simConfig = Get-Content -Raw -LiteralPath (Join-Path $sim 'profile.tsv')
if ($buildConfig -ne $simConfig) { throw 'Build and simulation profiles differ.' }
& $Python (Join-Path $PSScriptRoot 'qualify.py') $out
if ($LASTEXITCODE -ne 0) { throw 'Post-route qualification failed.' }
Push-Location -LiteralPath $out
try {
    & $Vivado -mode batch -nojournal -log image.log -source (Join-Path $PSScriptRoot 'image.tcl') -tclargs $out
    if ($LASTEXITCODE -ne 0 -or -not (Select-String -LiteralPath image.log -SimpleMatch 'GATE1B_IMAGE_COMPLETE' -Quiet)) {
        throw 'Vivado image generation did not complete.'
    }
} finally { Pop-Location }
