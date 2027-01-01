param(
  [Parameter(Mandatory=$true)][string]$Vectors,
  [Parameter(Mandatory=$true)][string]$Results,
  [switch]$StressPaReady
)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$Vectors = (Resolve-Path $Vectors).Path
$temp = Join-Path ([IO.Path]::GetTempPath()) ('DSM_V23_XSIM_' + [guid]::NewGuid().ToString('N'))
$runner = 'verification\directed\subsystem\tx_frontend'
if (Test-Path -LiteralPath $Results) { throw "Results already exists: $Results" }
New-Item -ItemType Directory -Path $Results, $temp | Out-Null
try {
  New-Item -ItemType Directory -Path (Join-Path $temp 'rtl'), (Join-Path $temp $runner) -Force | Out-Null
  foreach ($subtree in @('common', 'control', 'datapath', 'rf_interface', 'top', 'core', 'interface')) {
    Copy-Item -LiteralPath (Join-Path $repo "rtl\$subtree") -Destination (Join-Path $temp 'rtl') -Recurse
  }
  Copy-Item -LiteralPath (Join-Path $repo "$runner\run_xsim_thermo5_i2_d1_axis.ps1") -Destination (Join-Path $temp $runner)
  Copy-Item -LiteralPath (Join-Path $repo "$runner\tb") -Destination (Join-Path $temp $runner) -Recurse
  Copy-Item -LiteralPath $Vectors -Destination (Join-Path $temp 'vectors') -Recurse
  & (Join-Path $temp "$runner\run_xsim_thermo5_i2_d1_axis.ps1") -VectorDir (Join-Path $temp 'vectors') -CenteredCubic -StressPaReady:$StressPaReady
} finally {
  Get-ChildItem (Join-Path $temp 'runs') -Recurse -Filter 'console_*.log' -ErrorAction SilentlyContinue |
    Copy-Item -Destination $Results
  Remove-Item -LiteralPath $temp -Recurse -Force
}
