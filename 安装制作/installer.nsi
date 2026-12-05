; 游戏大厅 · Win7 x86 完整离线包 安装器（NSIS 3.10 / Unicode / 简体中文）
; 生成物：发布\游戏大厅_v1.2_安装程序.exe
; 安装到 %LOCALAPPDATA%\Programs\游戏大厅（当前用户，不需要管理员）
; 包内已带 WebView2 109 固定版运行时，Win7 SP1 / 8 / 8.1 不联网也能跑。

Unicode true
!include "MUI2.nsh"
!include "LogicLib.nsh"
!include "WinVer.nsh"
!include "FileFunc.nsh"

!define APPNAME   "游戏大厅"
!ifndef VERSION
  !define VERSION "1.2"
!endif
!define PUBLISHER "EndlessField"
!define REGROOT   "Software\EndlessField\GameHall"
!define UNINSTKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\GameHall"
!ifndef PAYLOAD
  !define PAYLOAD "stage\payload"
!endif
!ifndef OUTFILE
  !define OUTFILE "..\发布\游戏大厅_v${VERSION}_安装程序.exe"
!endif

Name "${APPNAME} v${VERSION}"
OutFile "${OUTFILE}"
InstallDir "$LOCALAPPDATA\Programs\游戏大厅"
InstallDirRegKey HKCU "${REGROOT}" "InstallPath"
RequestExecutionLevel user
SetCompressor /SOLID lzma
SetCompressorDictSize 64
XPStyle on
CRCCheck on
BrandingText "${APPNAME} v${VERSION} · Win7 x86 完整离线包"

!define MUI_ICON   "${PAYLOAD}\photo.ico"
!define MUI_UNICON "${PAYLOAD}\photo.ico"
!define MUI_ABORTWARNING
!define MUI_FINISHPAGE_RUN "$INSTDIR\游戏大厅.exe"
!define MUI_FINISHPAGE_RUN_TEXT "立即启动游戏大厅"
!define MUI_WELCOMEPAGE_TITLE "${APPNAME} v${VERSION}"
!define MUI_WELCOMEPAGE_TEXT "本安装包是完整离线包，已内置 WebView2 109 固定版运行时，$\r$\n解压/安装后无需联网即可游玩。$\r$\n$\r$\n· Windows 7 SP1 / 8 / 8.1：使用包内 109 运行时（微软最后支持 Win7 的版本）$\r$\n· Windows 10 / 11：优先使用系统自带的 WebView2，缺失时自动用包内的$\r$\n$\r$\nWindows 7 请确认已安装 SP1 和 KB4474419（SHA-2 代码签名支持）。$\r$\n$\r$\n默认安装到当前用户目录，不需要管理员权限。"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "SimpChinese"

Function .onInit
  ${IfNot} ${AtLeastWin7}
    MessageBox MB_ICONSTOP "游戏大厅需要 Windows 7 SP1 或更高版本。"
    Abort
  ${EndIf}
  ${IfNot} ${Silent}
    ReadRegStr $0 HKCU "${REGROOT}" "InstallPath"
    ${If} $0 != ""
    ${AndIf} ${FileExists} "$0\游戏大厅.exe"
      MessageBox MB_YESNO|MB_ICONQUESTION "检测到已安装：$\r$\n$0$\r$\n$\r$\n继续将覆盖安装/升级，是否继续？" IDYES upgrade_ok
      Abort
      upgrade_ok:
    ${EndIf}
  ${EndIf}
FunctionEnd

Section "游戏大厅" SecMain
  SectionIn RO
  SetOutPath "$INSTDIR"
  File /r "${PAYLOAD}\*.*"
  WriteUninstaller "$INSTDIR\卸载游戏大厅.exe"

  CreateDirectory "$SMPROGRAMS\${APPNAME}"
  CreateShortCut "$SMPROGRAMS\${APPNAME}\${APPNAME}.lnk" "$INSTDIR\游戏大厅.exe" "" "$INSTDIR\photo.ico" 0
  CreateShortCut "$SMPROGRAMS\${APPNAME}\卸载${APPNAME}.lnk" "$INSTDIR\卸载游戏大厅.exe" "" "$INSTDIR\photo.ico" 0
  CreateShortCut "$DESKTOP\${APPNAME}.lnk" "$INSTDIR\游戏大厅.exe" "" "$INSTDIR\photo.ico" 0

  WriteRegStr HKCU "${REGROOT}" "InstallPath" "$INSTDIR"
  WriteRegStr HKCU "${REGROOT}" "Version" "${VERSION}"

  WriteRegStr   HKCU "${UNINSTKEY}" "DisplayName"     "${APPNAME}"
  WriteRegStr   HKCU "${UNINSTKEY}" "DisplayVersion"  "${VERSION}"
  WriteRegStr   HKCU "${UNINSTKEY}" "Publisher"       "${PUBLISHER}"
  WriteRegStr   HKCU "${UNINSTKEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr   HKCU "${UNINSTKEY}" "DisplayIcon"     "$INSTDIR\photo.ico"
  WriteRegStr   HKCU "${UNINSTKEY}" "UninstallString" '"$INSTDIR\卸载游戏大厅.exe"'
  WriteRegStr   HKCU "${UNINSTKEY}" "QuietUninstallString" '"$INSTDIR\卸载游戏大厅.exe" /S'
  WriteRegDWORD HKCU "${UNINSTKEY}" "NoModify" 1
  WriteRegDWORD HKCU "${UNINSTKEY}" "NoRepair" 1
  WriteRegStr   HKCU "${UNINSTKEY}" "InstallDate" "${__DATE__}"

  ${GetSize} "$INSTDIR" "/S=0K" $0 $1 $2
  IntFmt $0 "0x%08X" $0
  WriteRegDWORD HKCU "${UNINSTKEY}" "EstimatedSize" "$0"
SectionEnd

Section "Uninstall"
  Delete "$DESKTOP\${APPNAME}.lnk"
  Delete "$SMPROGRAMS\${APPNAME}\${APPNAME}.lnk"
  Delete "$SMPROGRAMS\${APPNAME}\卸载${APPNAME}.lnk"
  RMDir  "$SMPROGRAMS\${APPNAME}"

  DeleteRegKey HKCU "${UNINSTKEY}"
  DeleteRegKey HKCU "${REGROOT}"

  ; NSIS 的 MessageBox 在 /S 静默卸载时照样弹出并卡住，必须自己判断 ${Silent}
  ${If} ${Silent}
    RMDir /r "$INSTDIR\_runtime"
  ${Else}
    IfFileExists "$INSTDIR\_runtime\*.*" 0 noSaves
      MessageBox MB_YESNO|MB_ICONQUESTION "是否同时删除存档和缓存？$\r$\n$\r$\n选择“否”会保留 _runtime 文件夹（玩家的关卡进度/设置都在里面）。" IDNO noSaves
      RMDir /r "$INSTDIR\_runtime"
    noSaves:
  ${EndIf}

  RMDir /r "$INSTDIR\game"
  RMDir /r "$INSTDIR\runtime"
  Delete "$INSTDIR\游戏大厅.exe"
  Delete "$INSTDIR\WebView2Loader.dll"
  Delete "$INSTDIR\games.json"
  Delete "$INSTDIR\photo.ico"
  Delete "$INSTDIR\VERSION.txt"
  Delete "$INSTDIR\version.json"
  Delete "$INSTDIR\README.md"
  Delete "$INSTDIR\使用说明.txt"
  Delete "$INSTDIR\卸载游戏大厅.exe"
  RMDir "$INSTDIR"
SectionEnd
