# This script runs on an isolated Windows runner. Scan the exact package and
# compare all extracted inputs before starting the installer.
param([Parameter(Mandatory)][ValidateSet('x86','x64')][string]$Arch)
$ErrorActionPreference='Stop'
Set-Location "$PSScriptRoot\.."
$setup = (Resolve-Path "build\VSS-0.1.0-beta.1-$Arch-Setup.exe").Path
$dest = "$env:RUNNER_TEMP\VSS-payload-$Arch"
$scanner = "$env:RUNNER_TEMP\av"
$db = (Resolve-Path 'build\signatures').Path
$ver = '1.5.5'
$zip = "$env:RUNNER_TEMP\clamav.zip"
curl.exe --fail --silent --show-error --location --retry 3 "https://github.com/Cisco-Talos/clamav/releases/download/clamav-$ver/clamav-$ver.win.x64.zip" -o $zip
if ($LASTEXITCODE -or (Get-FileHash $zip).Hash -ne '90169f5e551010bfbd0208b50d9b2fa8988ef396cccbd46b0cc8cae03e22a4a4') {
    throw 'Unexpected ClamAV package'
}
Expand-Archive -LiteralPath $zip -DestinationPath $scanner
$clamscan = "$scanner\clamav-$ver.win.x64\clamscan.exe"
& 7z x -y "-o$dest" $setup
if ($LASTEXITCODE) { throw 'Cannot unpack installer' }
python tests/verify-payload.py $Arch $dest
if ($LASTEXITCODE) { throw 'Payload mismatch' }
if (!(Test-Path "$dest\Uninstall.exe")) { throw 'Missing uninstaller' }
$report = "build\scan-$Arch.txt"
$version = & $clamscan "--database=$db" --version
if ($LASTEXITCODE) { throw 'Missing scanner' }
$version | Tee-Object -FilePath $report
$hash = (Get-FileHash $setup).Hash
"SHA256 $hash  $(Split-Path $setup -Leaf)" | Tee-Object -Append -FilePath $report
$result = & $clamscan "--database=$db" --fail-if-cvd-older-than=3 --recursive --max-filesize=100M --max-scansize=400M --stdout $setup $dest
$code = $LASTEXITCODE
$result | Tee-Object -Append -FilePath $report
$expected = 1 + @(Get-ChildItem $dest -File -Recurse).Count
if ($code -ne 0 -or !($result -match '^Infected files: 0$') -or !($result -match "^Scanned files: $expected$") -or
    ($result -match ' ERROR$| FOUND$|^Total errors: [1-9]')) {
    throw "Scan incomplete or detection. Code $code, expected $expected files."
}
if ((Get-FileHash $setup).Hash -ne $hash) { throw 'Installer changed during scan' }
