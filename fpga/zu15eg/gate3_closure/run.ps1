param(
    [Parameter(Mandatory)][ValidateSet('ef1','mash11')][string]$Sku,
    [Parameter(Mandatory)][ValidateSet('build','socsim','bd')][string]$Action,
    [Parameter(Mandatory)][string]$Output,
    [Parameter(Mandatory)][string]$BoardDesign,
    [string]$Python = 'python',
    [string]$Vivado = 'D:/AMDDesignTools/2026.1/Vivado/bin/vivado.bat'
)
$ErrorActionPreference = 'Stop'
if (Test-Path -LiteralPath $Output) { throw 'Choose a fresh output directory.' }
$board = (Resolve-Path -LiteralPath $BoardDesign).Path
$run = (New-Item -ItemType Directory -Path $Output).FullName
Set-Content -Encoding ascii (Join-Path $run 'profile.tsv') "$Sku half generic"
& $Python (Join-Path $PSScriptRoot '../gate1a/golden.py') $Sku $run
if ($LASTEXITCODE -ne 0) { throw 'Golden vector generation failed.' }
& $Python (Join-Path $PSScriptRoot '../gate2/board_preset.py') $board (Join-Path $run 'board_preset.tcl')
if ($LASTEXITCODE -ne 0) { throw 'Vendor preset extraction failed.' }
Push-Location -LiteralPath $run
try {
    & $Vivado -mode batch -nojournal -log vivado.log -source (Join-Path $PSScriptRoot 'project.tcl') -tclargs $Sku $Action $run
    if ($LASTEXITCODE -ne 0) { throw "Candidate Vivado flow failed in $run" }
    if ($Action -eq 'socsim') {
        $sim = Join-Path $run 'project/gate2.sim/sim_1/behav/xsim'
        if (!(Select-String -LiteralPath (Join-Path $sim 'simulate.log') -SimpleMatch GATE2_PS_VIP_PASS -Quiet)) {
            throw "Candidate PS VIP did not complete in $sim"
        }
        & $Python (Join-Path $PSScriptRoot '../gate2/compare.py') $Sku $run (Join-Path $sim 'soc_capture.csv') socsim |
            Tee-Object -FilePath (Join-Path $run 'golden_compare.log')
        if ($LASTEXITCODE -ne 0) { throw 'Candidate golden comparison failed.' }
    }
} finally {
    Pop-Location
}
