param(
    [Parameter(Mandatory)][ValidateSet('ef1','mash11')][string]$Sku,
    [Parameter(Mandatory)][ValidateSet('low','half','full')][string]$Rate,
    [Parameter(Mandatory)][ValidateSet('sim','fifo','build','synth')][string]$Action,
    [Parameter(Mandatory)][string]$Output,
    [ValidateSet('generic','xpm')][string]$Fifo = 'generic',
    [string]$Vivado = 'D:/AMDDesignTools/2026.1/Vivado/bin/vivado.bat',
    [string]$Python = 'python'
)
$ErrorActionPreference = 'Stop'
if (Test-Path -LiteralPath $Output) { throw 'Use a fresh output directory.' }
$out = (New-Item -ItemType Directory -Path $Output).FullName
Set-Content -Encoding ascii -LiteralPath (Join-Path $out 'profile.tsv') -Value "$Sku $Rate $Fifo"
$golden = Join-Path $PSScriptRoot '../gate1a/golden.py'
& $Python $golden $Sku $out
if ($LASTEXITCODE -ne 0) { throw 'Python oracle preparation failed.' }

Push-Location -LiteralPath $out
try {
    & $Vivado -mode batch -nojournal -log vivado.log -source (Join-Path $PSScriptRoot 'project.tcl') -tclargs $Sku $Rate $Fifo $Action $out
    if ($LASTEXITCODE -ne 0) { throw "Vivado failed. See $out/vivado.log." }
    if ($Action -in 'sim','fifo') {
        $simLog = Join-Path $out 'project/gate1b.sim/sim_1/behav/xsim/simulate.log'
        if (Select-String -LiteralPath $simLog -Pattern '^(Error|Fatal):' -Quiet) {
            throw "XSim assertion or fatal error. See $simLog."
        }
    }
    if ($Action -eq 'fifo' -and
        -not (Select-String -LiteralPath vivado.log -SimpleMatch 'GATE1B_FIFO_PASS' -Quiet)) {
        throw 'FIFO protocol PASS marker missing.'
    }
    if ($Action -eq 'sim') {
        if (-not (Select-String -LiteralPath vivado.log -SimpleMatch 'GATE1A_PROTOCOL_PASS' -Quiet)) {
            throw 'Protocol PASS marker missing.'
        }
        $capture = Join-Path $out 'project/gate1b.sim/sim_1/behav/xsim/capture.csv'
        & $Python $golden $Sku $out --capture $capture | Tee-Object -FilePath golden_compare.log
        if ($LASTEXITCODE -ne 0) { throw 'Python golden comparison failed.' }
    }
} finally { Pop-Location }
