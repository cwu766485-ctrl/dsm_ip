param(
    [Parameter(Mandatory)][string]$Port,
    [Parameter(Mandatory)][string]$Output,
    [ValidateRange(1,3600)][int]$Seconds = 120,
    [switch]$Gate2
)
$ErrorActionPreference = 'Stop'
if (Test-Path -LiteralPath $Output) { throw 'Use a fresh UART transcript.' }
if ($Port -notmatch '^COM\d+$') { throw 'Specify the actual Windows COM port.' }
$serial = New-Object System.IO.Ports.SerialPort($Port,115200,[System.IO.Ports.Parity]::None,8,[System.IO.Ports.StopBits]::One)
$serial.Handshake = [System.IO.Ports.Handshake]::None
$serial.DtrEnable = $false
$serial.RtsEnable = $false
$writer = New-Object System.IO.StreamWriter([System.IO.Path]::GetFullPath($Output),$false,[System.Text.Encoding]::ASCII)
$recent = ''
try {
    $serial.Open()
    $clock = [Diagnostics.Stopwatch]::StartNew()
    Write-Host "UART_READY $Port 115200 8N1"
    while ($clock.Elapsed.TotalSeconds -lt $Seconds) {
        $chunk = $serial.ReadExisting()
        if ($chunk.Length) {
            $writer.Write($chunk); $writer.Flush()
            $recent += $chunk
            if ($recent.Length -gt 4096) { $recent = $recent.Substring($recent.Length-4096) }
            if (-not $Gate2 -and $recent -match 'G3_COMPLETE\r?\n') { break }
        }
        Start-Sleep -Milliseconds 20
    }
} finally {
    if ($serial.IsOpen) { $serial.Close() }
    $serial.Dispose(); $writer.Dispose()
}
Write-Host 'UART_CAPTURE_CLOSED. Run uart_check.py to evaluate the transcript.'
