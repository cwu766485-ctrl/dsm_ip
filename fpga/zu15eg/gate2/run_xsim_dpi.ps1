param(
    [Parameter(Mandatory)][ValidateSet('ef1','mash11')][string]$Sku,
    [Parameter(Mandatory)][string]$Output,
    [string]$VivadoRoot = 'D:/AMDDesignTools/2026.1/Vivado',
    [string]$Python = 'python'
)
$ErrorActionPreference = 'Stop'
if (Test-Path -LiteralPath $Output) { throw 'Use a fresh output directory.' }
$here = $PSScriptRoot
$repo = (Resolve-Path (Join-Path $here '../../..')).Path
$driver = Join-Path $repo 'sw/thermo5_driver'
$out = (New-Item -ItemType Directory -Path $Output).FullName

function Read-SourceList([string]$Relative) {
    foreach ($entry in Get-Content -LiteralPath (Join-Path $repo $Relative)) {
        $entry = $entry.Trim()
        if (!$entry -or $entry.StartsWith('#')) { continue }
        if ($entry.StartsWith('-f ')) {
            Read-SourceList $entry.Substring(3)
        } else {
            (Join-Path $repo $entry).Replace('\','/')
        }
    }
}

$rtl = @(Read-SourceList "filelists/${Sku}_fpga.f")
$rtl += @('logic','epoch','stage','status' | ForEach-Object { Join-Path $here "thermo5_gate2_$_.sv" })
$rtl += @(Join-Path $here '../gate1b/thermo5_gate1b_harness.sv')
$rtl += @(Join-Path $here '../gate1b/thermo5_gate1b_reset.sv')
$rtl += @(Join-Path $here 'tb_gate2.sv')
$entry = Join-Path $out 'gate2_dpi_top.sv'
$params = if ($Sku -eq 'ef1') { '.ARCH(1), .ORDER(1), .STEP(7168)' } else { '.ARCH(3), .ORDER(2), .STEP(5120)' }
Set-Content -Encoding ascii -LiteralPath $entry -Value "module gate2_dpi_top; tb_gate2 #($params) dut(); endmodule"
$rtl += $entry
$rtl | Select-Object -Unique | ForEach-Object {
    'sv work "' + $_.Replace('\','/') + '"'
} | Set-Content -Encoding ascii (Join-Path $out 'sources.prj')
& $Python (Join-Path $here '../gate1a/golden.py') $Sku $out
if ($LASTEXITCODE -ne 0) { throw 'Oracle generation failed.' }

Push-Location -LiteralPath $out
try {
    & (Join-Path $VivadoRoot 'bin/xsc.bat') --mt 2 --gcc_compile_options "-I$driver" `
        --gcc_compile_options "-I$driver/examples" --gcc_compile_options "-I$here/fw" `
        (Join-Path $here 'gate2_dpi.c') (Join-Path $driver 'thermo5_drv.c') `
        (Join-Path $driver 'examples/tx_basic.c')
    if ($LASTEXITCODE -ne 0) { throw 'XSim C compilation failed.' }
    & (Join-Path $VivadoRoot 'bin/xvlog.bat') -sv -d GATE2_DPI -prj sources.prj
    if ($LASTEXITCODE -ne 0) { throw 'XSim RTL compilation failed.' }
    & (Join-Path $VivadoRoot 'bin/xelab.bat') -sv_root xsim.dir/work/xsc -sv_lib dpi `
        -L xpm gate2_dpi_top -s gate2_dpi
    if ($LASTEXITCODE -ne 0) { throw 'XSim DPI elaboration failed.' }
    & (Join-Path $VivadoRoot 'bin/xsim.bat') gate2_dpi -runall -log simulate.log
    if ($LASTEXITCODE -ne 0 -or
        -not (Select-String -LiteralPath simulate.log -Pattern '^GATE2_DPI_PASS' -Quiet)) {
        throw 'XSim DPI regression failed.'
    }
    & $Python (Join-Path $here 'compare.py') $Sku $out (Join-Path $out 'soc_capture.csv') dpi |
        Tee-Object -FilePath golden_compare.log
    if ($LASTEXITCODE -ne 0) { throw 'DPI PA comparison failed.' }
} finally { Pop-Location }
