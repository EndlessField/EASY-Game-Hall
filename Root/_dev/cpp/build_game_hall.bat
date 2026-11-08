@echo off
rem ============================================================
rem  Game Hall (single-WebView2 launcher) build script
rem  Lives in <root>\_dev\cpp\ ; output goes up two levels to <root>\
rem  Output: <root>\_build_hall.exe -> renamed by rename_hall.js
rem  Sources: GameHall.cpp + HallPage.hpp + GameHall.manifest + wv2sdk
rem
rem  Default = 32-bit (x86): runs natively on 32-bit Windows and under WOW64 on
rem  64-bit Windows, so one binary covers both. CRT is static (/MT) and the
rem  WebView2 loader is imported from WebView2Loader.dll (shipped next to the
rem  exe), NOT the static loader: WebView2LoaderStatic.lib pulls in
rem  EventSetInformation (Windows 8+), so the exe would fail to load on
rem  Windows 7 with "entry point not found".
rem  Pass "x64" only if you explicitly want a 64-bit build:
rem      build_game_hall.bat x64
rem  NOTE: keep this file ASCII-only. UTF-8 Chinese comments break cmd.exe
rem        (it reads .bat in the OEM code page).
rem ============================================================
setlocal
set ARCH=%1
if "%ARCH%"=="" set ARCH=x86
if /i "%ARCH%"=="x86" goto archok
if /i "%ARCH%"=="x64" goto archok
echo usage: build_game_hall.bat [x86^|x64]   (default x86)
exit /b 1
:archok

set "SRC=%~dp0"
set "ROOT=%SRC%..\..\"
set "WV=%SRC%wv2sdk\build\native\%ARCH%"
if not exist "%WV%\WebView2Loader.dll.lib" (echo BUILD FAILED: WebView2Loader.dll.lib missing for %ARCH% & exit /b 1)

set "VCVARS=C:\Users\Admin\New\VC\Auxiliary\Build\vcvarsall.bat"
if not exist "%VCVARS%" set "VCVARS=C:\Program Files\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvarsall.bat"
if not exist "%VCVARS%" set "VCVARS=C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvarsall.bat"
if not exist "%VCVARS%" (echo BUILD FAILED: vcvarsall.bat not found & exit /b 1)
call "%VCVARS%" %ARCH% >nul
if errorlevel 1 (echo BUILD FAILED: VC environment for %ARCH% not found & exit /b 1)

cd /d "%SRC%"
cl /nologo /utf-8 /EHsc /std:c++17 /DUNICODE /D_UNICODE /D_WIN32_WINNT=0x0601 /O2 /MT ^
   /I"%SRC%wv2sdk\build\native\include" ^
   GameHall.cpp "%WV%\WebView2Loader.dll.lib" ^
   /link user32.lib shell32.lib ole32.lib gdi32.lib shlwapi.lib version.lib advapi32.lib ^
   /MANIFEST:EMBED /MANIFESTINPUT:"%SRC%GameHall.manifest" /MANIFESTUAC:"level='asInvoker' uiAccess='false'" ^
   /SUBSYSTEM:WINDOWS /OUT:"%ROOT%_build_hall.exe"
if errorlevel 1 (echo BUILD FAILED & exit /b 1)
del /q GameHall.obj >nul 2>nul

rem runtime dependency: WebView2Loader.dll must sit next to the exe
copy /Y "%WV%\WebView2Loader.dll" "%ROOT%WebView2Loader.dll" >nul
if errorlevel 1 (echo BUILD FAILED: cannot copy WebView2Loader.dll & exit /b 1)

echo BUILD OK (%ARCH%) - renaming + refreshing the generated hall page (_runtime\hall.html)
node "%SRC%rename_hall.js" %ARCH%


