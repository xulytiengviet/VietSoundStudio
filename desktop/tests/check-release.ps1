# Run on the exact final files on a dedicated Windows audit machine, before distribution.
# This only produces evidence. It cannot approve or publish a release.
param(
    [Parameter(Mandatory)][string]$Setup,
    [Parameter(Mandatory)][string]$Payload,
    [Parameter(Mandatory)][ValidatePattern('^[0-9a-fA-F]{40}$')][string]$PublisherThumbprint
)
$ErrorActionPreference='Stop'
$installer = Get-Item -LiteralPath $Setup
$dir = Get-Item -LiteralPath $Payload
if ($installer.PSIsContainer -or !$dir.PSIsContainer) { throw 'Expected installer file and staged application directory' }
$state = Get-MpComputerStatus
if (!$state.AntivirusEnabled -or !$state.RealTimeProtectionEnabled -or $state.DefenderSignaturesOutOfDate) {
    throw 'An active Defender with current signatures is required'
}
$scanner = Join-Path $env:ProgramFiles 'Windows Defender\MpCmdRun.exe'
if (!(Test-Path -LiteralPath $scanner)) { throw 'Defender scanner missing' }
$records = @()
$files = @($installer)
foreach ($name in @('VietSoundStudio.exe','vss.dll','onnxruntime.dll','vi.int8.onnx','vi.tsv')) {
    $files += Get-Item -LiteralPath (Join-Path $dir.FullName $name)
}
$scanStarted = Get-Date
foreach ($target in @($installer,$dir)) {
    & $scanner -Scan -ScanType 3 -File $target.FullName | Out-Host
    if ($LASTEXITCODE -ne 0) { throw "Defender detection or scan failure: $($target.Name)" }
}
if (Get-MpThreatDetection | Where-Object { $_.InitialDetectionTime -ge $scanStarted }) { throw "Defender reported a detection during QA" }
foreach ($item in $files) {
    $digest = (Get-FileHash -LiteralPath $item.FullName -Algorithm SHA256).Hash
    $signedBy = $null
    if ($item -eq $installer -or $item.Name -in @('VietSoundStudio.exe','vss.dll')) {
        $sig = Get-AuthenticodeSignature -LiteralPath $item.FullName
        if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Thumbprint -ne $PublisherThumbprint -or !$sig.TimeStamperCertificate) {
            throw "Invalid, unexpected or untimestamped publisher: $($item.Name)"
        }
        $signedBy = $sig.SignerCertificate.Subject
    }
    $records += [ordered]@{file=$item.Name;sha256=$digest;publisher=$signedBy}
}
[ordered]@{
    utc=[datetime]::UtcNow.ToString('o')
    signatures=$state.AntivirusSignatureVersion
    checks='Defender and publisher checks only. Manual QA still required.'
    files=$records
} | ConvertTo-Json -Depth 4
