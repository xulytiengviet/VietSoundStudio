param([ValidateSet('x86','x64')][string]$Arch = 'x64')
$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vs = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (!$vs) { throw 'Visual Studio C++ tools required' }
Import-Module "$vs\Common7\Tools\Microsoft.VisualStudio.DevShell.dll"
Enter-VsDevShell -VsInstallPath $vs -SkipAutomaticLocation -DevCmdArguments "-arch=$Arch -host_arch=x64"
$out = "build\$Arch"
New-Item $out -ItemType Directory -Force | Out-Null
$ort = "build\ort\runtimes\win-$Arch\native"
& cl.exe /nologo /utf-8 /std:c++17 /O2 /MT /EHsc /GS /guard:cf /LD /Ibuild\ort\build\native\include native\vss.cpp "/Fo$out\vss.obj" /link "$ort\onnxruntime.lib" "/OUT:$out\vss.dll" /DYNAMICBASE /NXCOMPAT /GUARD:CF
if ($LASTEXITCODE) { throw 'Native build failed' }
& "$env:windir\Microsoft.NET\Framework\v4.0.30319\csc.exe" /nologo /codepage:65001 /optimize+ /target:winexe "/platform:$Arch" "/out:$out\VietSoundStudio.exe" /win32icon:build\VSS.ico /r:System.Windows.Forms.dll /r:System.Drawing.dll ui\Engine.cs ui\Studio.cs
if ($LASTEXITCODE) { throw 'WinForms build failed' }
$crt = Get-ChildItem "$env:VCToolsRedistDir\$Arch\Microsoft.VC*.CRT" -Directory | Select-Object -First 1
if (!$crt) { throw 'Missing app-local C++ redistributable' }
$files = @('msvcp140.dll','msvcp140_1.dll','vcruntime140.dll')
if ($Arch -eq 'x64') { $files += 'vcruntime140_1.dll' }
foreach ($file in $files) { Copy-Item (Join-Path $crt.FullName $file) $out }
Get-ChildItem $out | Select-Object Name,Length | Format-Table
if (!(Test-Path "$out\VietSoundStudio.exe")) { throw 'WinForms output missing' }
$nsis = "${env:ProgramFiles(x86)}\NSIS\makensis.exe"
if (!(Test-Path $nsis)) { $nsis = (Get-Command makensis.exe).Source }
& $nsis /V2 /DAPPLOCAL "/DARCH=$Arch" setup.nsi
if ($LASTEXITCODE) { throw 'Installer build failed' }
$setup = (Resolve-Path "build\VSS-0.1.0-beta.1-$Arch-Setup.exe").Path
Get-FileHash $setup -Algorithm SHA256 | Format-List
