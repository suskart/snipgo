@echo off
setlocal
cd /d "%~dp0"
call :toolchain
if errorlevel 1 exit /b 1
for /f "tokens=3" %%v in ('findstr /C:"#define SNIPLITE_VERSION" src\common.h') do set V=%%v
set V=%V:L"=%
set V=%V:"=%
if not exist build\dist mkdir build\dist
rem the release build checks this repo for updates, and lands in dist ready to upload
set "SNIPLITE_UPDATE_REPO=/suskart/sniplite"
set "SNIPLITE_OUT=build\dist\sniplite_%V%_portable_x64.exe"
echo [build] compiling sniplite %V% (update check: suskart/sniplite)...
call build.bat
if errorlevel 1 (
  echo [error] build failed. see the messages above.
  pause
  exit /b 1
)
echo [pack] done. output folder: build\dist
dir /b build\dist
pause
exit /b 0

:toolchain
where gcc >nul 2>nul
if not errorlevel 1 (
  where windres >nul 2>nul
  if not errorlevel 1 exit /b 0
)
for %%d in ("G:\obj2\w64devkit\w64devkit\bin" "C:\w64devkit\bin" "D:\w64devkit\bin" "%USERPROFILE%\w64devkit\bin") do (
  if exist "%%~d\gcc.exe" (
    set "PATH=%%~d;%PATH%"
    exit /b 0
  )
)
echo [error] gcc / windres not found.
echo Install w64devkit and add its bin folder to PATH,
echo or extract it to G:\obj2\w64devkit\w64devkit (this script finds it automatically).
pause
exit /b 1
