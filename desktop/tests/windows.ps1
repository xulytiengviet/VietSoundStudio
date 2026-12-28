# Run on a disposable Windows QA image only.
param([ValidateSet('x86','x64')][string]$Arch)
$ErrorActionPreference='Stop'
Set-Location "$PSScriptRoot\.."
$setup = (Resolve-Path "build\VSS-0.1.0-beta.1-$Arch-Setup.exe").Path
$folder = "$env:LOCALAPPDATA\Programs\VietSoundStudio-$Arch"
if (Test-Path $folder) { throw "Use a clean QA image. Existing installation: $folder" }
function Invoke-Checked([string]$Path, [string]$Arguments) {
  $proc = Start-Process -FilePath $Path -ArgumentList $Arguments -Wait -PassThru
  if ($proc.ExitCode -ne 0) { throw "$Path returned $($proc.ExitCode)" }
}
$mp = Get-MpComputerStatus -ErrorAction SilentlyContinue
if ($mp -and $mp.AntivirusEnabled -and $mp.RealTimeProtectionEnabled -and !$mp.DefenderSignaturesOutOfDate) {
  $start = Get-Date
  Start-MpScan -ScanType CustomScan -ScanPath $setup
  if (Get-MpThreatDetection | Where-Object { $_.InitialDetectionTime -ge $start }) { throw 'Defender detection' }
  Write-Host "QA installer scan finished, Defender signatures $($mp.AntivirusSignatureVersion)"
} else {
  Write-Warning 'Defender unavailable or signatures outdated. No antivirus clearance.'
}
$hash = (Get-FileHash $setup).Hash
$scan = "build\scan-$Arch.txt"
if (!(Select-String -LiteralPath $scan -SimpleMatch "SHA256 $hash ")) { throw 'Scan report mismatch' }
$rule = "VSS-offline-$Arch-" + [guid]::NewGuid()
$exe = "$folder\VietSoundStudio.exe"
New-NetFirewallRule -Name $rule -DisplayName $rule -Program $exe -Direction Outbound -Action Block -Profile Any | Out-Null
Invoke-Checked $setup '/S'
try {
  $files = Get-ChildItem -LiteralPath $folder -File
  foreach ($item in $files) {
    if ($item.Name -eq 'Uninstall.exe') { continue }
    $reference = Join-Path "$env:RUNNER_TEMP\VSS-payload-$Arch" $item.Name
    if ((Get-FileHash $item.FullName).Hash -ne (Get-FileHash $reference).Hash) { throw "Installed payload differs: $item" }
  }
  $test = Join-Path $env:TEMP ("VSS Việt " + [guid]::NewGuid())
  Invoke-Checked $exe ('--self-test "' + $test + '"')
  $wav = @(Get-ChildItem $test -File)
  if ($wav.Count -ne 1 -or $wav[0].Extension -ne '.wav') { throw 'Incomplete output' }
  Get-FileHash $wav[0].FullName | Format-List
  $ui = Start-Process $exe -PassThru
  try {
    if (!$ui.WaitForInputIdle(15000)) { throw 'UI startup timeout' }
    Start-Sleep 2
    $ui.Refresh()
    if ($ui.HasExited -or !$ui.Responding -or $ui.MainWindowTitle -ne 'VietSoundStudio') { throw 'Invalid window' }
  } finally {
    if (!$ui.HasExited) { $null=$ui.CloseMainWindow(); if (!$ui.WaitForExit(5000)) { throw 'UI close timeout' } }
  }
} finally {
  Remove-NetFirewallRule -Name $rule
  Invoke-Checked "$folder\Uninstall.exe" '/S'
  if (Test-Path "$folder\VietSoundStudio.exe") { throw 'Uninstall failed' }
}

if ((Get-FileHash $setup).Hash -ne $hash) { throw 'Setup changed during test' }
"Windows Server 2022 ($Arch) - install, offline WAV, cancellation, UI and uninstall passed." | Add-Content $scan
Get-Content $scan
