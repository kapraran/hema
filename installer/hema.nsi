; Hema per-user Windows installer. Built by `.\build.ps1 -Installer`.
Unicode true
!include "MUI2.nsh"
!include "LogicLib.nsh"
!include "WinMessages.nsh"

!ifndef HEMA_VERSION
  !define HEMA_VERSION "0.5.0"
!endif
!ifndef HEMA_V4
  !define HEMA_V4 "0.4.0.0"
!endif
!ifndef HEMA_SOURCE
  !define HEMA_SOURCE ".."
!endif

!define REG_UNINSTALL "Software\Microsoft\Windows\CurrentVersion\Uninstall\Hema"
!define PROG_ID "Hema.File"
!define REG_CAPS "Software\Hema\Capabilities"

!macro AssocExt EXT
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe\SupportedTypes" "${EXT}" ""
  WriteRegStr HKCU "Software\Classes\${EXT}\OpenWithProgids" "${PROG_ID}" ""
  WriteRegStr HKCU "${REG_CAPS}\FileAssociations" "${EXT}" "${PROG_ID}"
!macroend

!macro UnassocExt EXT
  DeleteRegValue HKCU "Software\Classes\${EXT}\OpenWithProgids" "${PROG_ID}"
!macroend

Name "Hema"
OutFile "${HEMA_SOURCE}\dist\hema-${HEMA_VERSION}-setup.exe"
InstallDir "$LOCALAPPDATA\Programs\Hema"
InstallDirRegKey HKCU "Software\Hema" "InstallDir"
RequestExecutionLevel user
SetCompressor /SOLID lzma
BrandingText "Hema ${HEMA_VERSION}"
ShowInstDetails nevershow
ShowUninstDetails nevershow

VIProductVersion "${HEMA_V4}"
VIFileVersion "${HEMA_V4}"
VIAddVersionKey "ProductName" "Hema"
VIAddVersionKey "FileDescription" "Hema editor setup"
VIAddVersionKey "FileVersion" "${HEMA_VERSION}"
VIAddVersionKey "ProductVersion" "${HEMA_VERSION}"
VIAddVersionKey "LegalCopyright" "MIT"
VIAddVersionKey "CompanyName" "Hema"

!define MUI_ICON "${HEMA_SOURCE}\assets\hema.ico"
!define MUI_UNICON "${HEMA_SOURCE}\assets\hema.ico"
!define MUI_ABORTWARNING
!define MUI_FINISHPAGE_RUN "$INSTDIR\hema.exe"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

Section "Hema" SEC_APP
  SectionIn RO
  SetOutPath "$INSTDIR"
  File "${HEMA_SOURCE}\hema.exe"
  File "${HEMA_SOURCE}\hema.com"
  File /oname=README.md "${HEMA_SOURCE}\README.md"
  File /oname=LICENSE.txt "${HEMA_SOURCE}\LICENSE"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  WriteRegStr HKCU "Software\Hema" "InstallDir" "$INSTDIR"
  WriteRegStr HKCU "Software\Hema" "Version" "${HEMA_VERSION}"
  WriteRegStr HKCU "${REG_UNINSTALL}" "DisplayName" "Hema"
  WriteRegStr HKCU "${REG_UNINSTALL}" "DisplayVersion" "${HEMA_VERSION}"
  WriteRegStr HKCU "${REG_UNINSTALL}" "Publisher" "Hema"
  WriteRegStr HKCU "${REG_UNINSTALL}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${REG_UNINSTALL}" "DisplayIcon" "$INSTDIR\hema.exe,0"
  WriteRegStr HKCU "${REG_UNINSTALL}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegStr HKCU "${REG_UNINSTALL}" "QuietUninstallString" '"$INSTDIR\Uninstall.exe" /S'
  WriteRegDWORD HKCU "${REG_UNINSTALL}" "NoModify" 1
  WriteRegDWORD HKCU "${REG_UNINSTALL}" "NoRepair" 1
  CreateShortCut "$SMPROGRAMS\Hema.lnk" "$INSTDIR\hema.exe" "" "$INSTDIR\hema.exe" 0
SectionEnd

Section "Add hema to PATH" SEC_PATH
  InitPluginsDir
  File /oname=$PLUGINSDIR\hema-path.ps1 "${HEMA_SOURCE}\installer\path.ps1"
  nsExec::ExecToLog 'powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$PLUGINSDIR\hema-path.ps1" -Action add -Dir "$INSTDIR"'
  Pop $0
  ${If} $0 != 0
    DetailPrint "Could not update PATH; add $INSTDIR by hand."
  ${EndIf}
SectionEnd

Section "Register file types (Open with / Default apps)" SEC_OPENWITH
  WriteRegStr HKCU "Software\Classes\${PROG_ID}" "" "Hema source file"
  WriteRegStr HKCU "Software\Classes\${PROG_ID}" "FriendlyTypeName" "Hema source file"
  WriteRegStr HKCU "Software\Classes\${PROG_ID}\DefaultIcon" "" "$INSTDIR\hema.exe,0"
  WriteRegStr HKCU "Software\Classes\${PROG_ID}\shell\open\command" "" '"$INSTDIR\hema.exe" "%1"'

  WriteRegStr HKCU "Software\Classes\Applications\hema.exe" "FriendlyAppName" "Hema"
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe\DefaultIcon" "" "$INSTDIR\hema.exe,0"
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe\shell\open\command" "" '"$INSTDIR\hema.exe" "%1"'

  WriteRegStr HKCU "${REG_CAPS}" "ApplicationName" "Hema"
  WriteRegStr HKCU "${REG_CAPS}" "ApplicationDescription" "Fast native text editor for Windows"
  WriteRegStr HKCU "Software\RegisteredApplications" "Hema" "${REG_CAPS}"

  !insertmacro AssocExt ".txt"
  !insertmacro AssocExt ".md"
  !insertmacro AssocExt ".json"
  !insertmacro AssocExt ".js"
  !insertmacro AssocExt ".ts"
  !insertmacro AssocExt ".go"
  !insertmacro AssocExt ".blood"
  !insertmacro AssocExt ".py"
  !insertmacro AssocExt ".rs"
  !insertmacro AssocExt ".c"
  !insertmacro AssocExt ".cpp"
  !insertmacro AssocExt ".html"
  !insertmacro AssocExt ".css"
  !insertmacro AssocExt ".yml"
  !insertmacro AssocExt ".yaml"
  !insertmacro AssocExt ".toml"
  !insertmacro AssocExt ".ini"
  !insertmacro AssocExt ".csv"
  !insertmacro AssocExt ".log"

  System::Call 'shell32.dll::SHChangeNotify(i 0x08000000, i 0, p 0, p 0)'
SectionEnd

Section "Uninstall"
  ; Stop PATH from pointing at a folder that is about to go.
  InitPluginsDir
  File /oname=$PLUGINSDIR\hema-path.ps1 "${HEMA_SOURCE}\installer\path.ps1"
  nsExec::ExecToLog 'powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$PLUGINSDIR\hema-path.ps1" -Action remove -Dir "$INSTDIR"'
  Pop $0

  ; Also clean up context menu keys left by older installers.
  DeleteRegKey HKCU "Software\Classes\*\shell\Hema"
  DeleteRegKey HKCU "Software\Classes\Directory\shell\Hema"
  DeleteRegKey HKCU "Software\Classes\Directory\Background\shell\Hema"

  !insertmacro UnassocExt ".txt"
  !insertmacro UnassocExt ".md"
  !insertmacro UnassocExt ".json"
  !insertmacro UnassocExt ".js"
  !insertmacro UnassocExt ".ts"
  !insertmacro UnassocExt ".go"
  !insertmacro UnassocExt ".blood"
  !insertmacro UnassocExt ".py"
  !insertmacro UnassocExt ".rs"
  !insertmacro UnassocExt ".c"
  !insertmacro UnassocExt ".cpp"
  !insertmacro UnassocExt ".html"
  !insertmacro UnassocExt ".css"
  !insertmacro UnassocExt ".yml"
  !insertmacro UnassocExt ".yaml"
  !insertmacro UnassocExt ".toml"
  !insertmacro UnassocExt ".ini"
  !insertmacro UnassocExt ".csv"
  !insertmacro UnassocExt ".log"

  DeleteRegValue HKCU "Software\RegisteredApplications" "Hema"
  DeleteRegKey HKCU "Software\Classes\${PROG_ID}"
  DeleteRegKey HKCU "Software\Classes\Applications\hema.exe"
  DeleteRegKey HKCU "Software\Hema"
  DeleteRegKey HKCU "${REG_UNINSTALL}"
  Delete "$SMPROGRAMS\Hema.lnk"
  Delete "$INSTDIR\hema.exe"
  Delete "$INSTDIR\hema.com"
  Delete "$INSTDIR\README.md"
  Delete "$INSTDIR\LICENSE.txt"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
  System::Call 'shell32.dll::SHChangeNotify(i 0x08000000, i 0, p 0, p 0)'
SectionEnd
