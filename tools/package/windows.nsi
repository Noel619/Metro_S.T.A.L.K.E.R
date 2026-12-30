Unicode true
Name "Tumansk · Siete nombres"
OutFile "Tumansk-0.2.12-Instalador.exe"
InstallDir "$LOCALAPPDATA\Programs\Tumansk"
RequestExecutionLevel user
SetCompressor zlib
LoadLanguageFile "${NSISDIR}\Contrib\Language files\Spanish.nlf"
Page directory
Page instfiles
UninstPage uninstConfirm
UninstPage instfiles

Section
  SetOutPath "$INSTDIR"
  File "Tumansk.exe"
  File "LEEME.txt"
  File /r "Licencias"
  WriteUninstaller "$INSTDIR\Desinstalar.exe"
  CreateShortCut "$SMPROGRAMS\Tumansk.lnk" "$INSTDIR\Tumansk.exe"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\Tumansk" "DisplayName" "Tumansk · Siete nombres"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\Tumansk" "DisplayVersion" "0.2.12"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\Tumansk" "UninstallString" '"$INSTDIR\Desinstalar.exe"'
SectionEnd

Section "Uninstall"
  Delete "$SMPROGRAMS\Tumansk.lnk"
  Delete "$INSTDIR\Tumansk.exe"
  Delete "$INSTDIR\LEEME.txt"
  Delete "$INSTDIR\Licencias\Godot.txt"
  Delete "$INSTDIR\Licencias\caveat.txt"
  Delete "$INSTDIR\Licencias\oswald.txt"
  Delete "$INSTDIR\Licencias\pt_mono.txt"
  Delete "$INSTDIR\Licencias\pt_sans.txt"
  RMDir "$INSTDIR\Licencias"
  Delete "$INSTDIR\Desinstalar.exe"
  RMDir "$INSTDIR"
  DeleteRegKey HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\Tumansk"
SectionEnd
