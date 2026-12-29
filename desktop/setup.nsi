Unicode true
!include "LogicLib.nsh"
!include "WinVer.nsh"
!define APP "VietSoundStudio"
!define TITLE "VietSoundStudio Desktop ${ARCH} (Beta 1)"
!define UNKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\VietSoundStudio-${ARCH}"
Name "${TITLE}"
OutFile "build\VSS-0.1.0-beta.1-${ARCH}-Setup.exe"
Icon "build\VSS.ico"
UninstallIcon "build\VSS.ico"
RequestExecutionLevel user
ManifestDPIAware true
InstallDir "$LOCALAPPDATA\Programs\VietSoundStudio-${ARCH}"
SetCompressor zlib
VIProductVersion 0.1.0.1
VIAddVersionKey "ProductName" "${TITLE}"
VIAddVersionKey "FileDescription" "VietSoundStudio offline Beta 1"
VIAddVersionKey "FileVersion" "0.1.0-beta.1"
VIAddVersionKey "LegalCopyright" "Copyright 2026 Long Ngo"
Page license
LicenseData "LICENSE"
Page instfiles
UninstPage uninstConfirm
UninstPage instfiles

Function .onInit
  ${IfNot} ${AtLeastWin10}
    MessageBox MB_OK "VSS requires Windows 10 or later." /SD IDOK
    Abort
  ${EndIf}
!if "${ARCH}" == "x64"
  ReadEnvStr $1 "ProgramW6432"
  ${If} $1 == ""
    MessageBox MB_OK "Choose the x86 version for 32-bit Windows." /SD IDOK
    Abort
  ${EndIf}
!endif
  ReadRegDWORD $0 HKLM "SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full" "Release"
  ${If} $0 < 528040
    MessageBox MB_OK "VSS requires .NET Framework 4.8." /SD IDOK
    Abort
  ${EndIf}
FunctionEnd

Section "Studio"
  SetShellVarContext current
  SetOutPath "$INSTDIR"
  File "build\${ARCH}\VietSoundStudio.exe"
  File "build\${ARCH}\vss.dll"
  File "build\ort\runtimes\win-${ARCH}\native\onnxruntime.dll"
  File "build\assets\vi.tsv"
  File "build\assets\vi.int8.onnx"
  File "build\assets\LICENSE"
  File "build\assets\NOTICE.txt"
  File "build\assets\ORT-LICENSE"
  File "build\assets\ORT-ThirdPartyNotices.txt"
!ifdef APPLOCAL
  File "build\${ARCH}\msvcp140.dll"
  File "build\${ARCH}\msvcp140_1.dll"
  File "build\${ARCH}\vcruntime140.dll"
!if "${ARCH}" == "x64"
  File "build\${ARCH}\vcruntime140_1.dll"
!endif
!endif
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateShortcut "$SMPROGRAMS\${TITLE}.lnk" "$INSTDIR\VietSoundStudio.exe"
  WriteRegStr HKCU "${UNKEY}" "DisplayName" "${TITLE}"
  WriteRegStr HKCU "${UNKEY}" "Publisher" "Long Ngo"
  WriteRegStr HKCU "${UNKEY}" "DisplayVersion" "0.1.0-beta.1"
  WriteRegStr HKCU "${UNKEY}" "DisplayIcon" "$INSTDIR\VietSoundStudio.exe"
  WriteRegStr HKCU "${UNKEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
SectionEnd

Section "Uninstall"
  SetShellVarContext current
  Delete "$SMPROGRAMS\${TITLE}.lnk"
  DeleteRegKey HKCU "${UNKEY}"
  Delete "$INSTDIR\VietSoundStudio.exe"
  Delete "$INSTDIR\vss.dll"
  Delete "$INSTDIR\onnxruntime.dll"
  Delete "$INSTDIR\vi.tsv"
  Delete "$INSTDIR\vi.int8.onnx"
  Delete "$INSTDIR\LICENSE"
  Delete "$INSTDIR\NOTICE.txt"
  Delete "$INSTDIR\ORT-LICENSE"
  Delete "$INSTDIR\ORT-ThirdPartyNotices.txt"
!ifdef APPLOCAL
  Delete "$INSTDIR\msvcp140.dll"
  Delete "$INSTDIR\msvcp140_1.dll"
  Delete "$INSTDIR\vcruntime140.dll"
!if "${ARCH}" == "x64"
  Delete "$INSTDIR\vcruntime140_1.dll"
!endif
!endif
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
SectionEnd
