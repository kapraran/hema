; Hema per-user Windows installer. Built by `.\build.ps1 -Installer`.
Unicode true
!include "MUI2.nsh"
!include "LogicLib.nsh"
!include "WinMessages.nsh"

!ifndef HEMA_VERSION
  !define HEMA_VERSION "0.4.0"
!endif
!ifndef HEMA_V4
  !define HEMA_V4 "0.4.0.0"
!endif
!ifndef HEMA_SOURCE
  !define HEMA_SOURCE ".."
!endif

!define REG_UNINSTALL "Software\Microsoft\Windows\CurrentVersion\Uninstall\Hema"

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

Section "Explorer context menu" SEC_MENU
  WriteRegStr HKCU "Software\Classes\*\shell\Hema" "" "Open with Hema"
  WriteRegStr HKCU "Software\Classes\*\shell\Hema" "Icon" "$INSTDIR\hema.exe,0"
  WriteRegStr HKCU "Software\Classes\*\shell\Hema\command" "" '"$INSTDIR\hema.exe" "%1"'
  WriteRegStr HKCU "Software\Classes\Directory\shell\Hema" "" "Open Folder with Hema"
  WriteRegStr HKCU "Software\Classes\Directory\shell\Hema" "Icon" "$INSTDIR\hema.exe,0"
  WriteRegStr HKCU "Software\Classes\Directory\shell\Hema\command" "" '"$INSTDIR\hema.exe" "%1"'
  WriteRegStr HKCU "Software\Classes\Directory\Background\shell\Hema" "" "Open Hema Here"
  WriteRegStr HKCU "Software\Classes\Directory\Background\shell\Hema" "Icon" "$INSTDIR\hema.exe,0"
  WriteRegStr HKCU "Software\Classes\Directory\Background\shell\Hema\command" "" '"$INSTDIR\hema.exe" "%V"'
SectionEnd

Section "Open with Hema" SEC_OPENWITH
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe" "FriendlyAppName" "Hema"
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe\DefaultIcon" "" "$INSTDIR\hema.exe,0"
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe\shell\open\command" "" '"$INSTDIR\hema.exe" "%1"'
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe\SupportedTypes" ".txt" ""
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe\SupportedTypes" ".md" ""
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe\SupportedTypes" ".json" ""
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe\SupportedTypes" ".js" ""
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe\SupportedTypes" ".ts" ""
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe\SupportedTypes" ".go" ""
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe\SupportedTypes" ".blood" ""
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe\SupportedTypes" ".py" ""
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe\SupportedTypes" ".rs" ""
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe\SupportedTypes" ".c" ""
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe\SupportedTypes" ".cpp" ""
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe\SupportedTypes" ".html" ""
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe\SupportedTypes" ".css" ""
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe\SupportedTypes" ".yml" ""
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe\SupportedTypes" ".yaml" ""
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe\SupportedTypes" ".toml" ""
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe\SupportedTypes" ".ini" ""
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe\SupportedTypes" ".csv" ""
  WriteRegStr HKCU "Software\Classes\Applications\hema.exe\SupportedTypes" ".log" ""
SectionEnd

Section "Uninstall"
  ; Stop PATH from pointing at a folder that is about to go.
  InitPluginsDir
  File /oname=$PLUGINSDIR\hema-path.ps1 "${HEMA_SOURCE}\installer\path.ps1"
  nsExec::ExecToLog 'powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$PLUGINSDIR\hema-path.ps1" -Action remove -Dir "$INSTDIR"'
  Pop $0

  DeleteRegKey HKCU "Software\Classes\*\shell\Hema"
  DeleteRegKey HKCU "Software\Classes\Directory\shell\Hema"
  DeleteRegKey HKCU "Software\Classes\Directory\Background\shell\Hema"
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
SectionEnd
