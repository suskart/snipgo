@echo off
rem Builds sniplite when the sources changed, then starts it.
rem Kept in plain ASCII: cmd shows mojibake for UTF-8 Chinese in .bat files.
setlocal
cd /d "%~dp0"
call :toolchain
if errorlevel 1 exit /b 1

rem skip the rebuild when build\sniplite.exe is newer than everything it is made of
if not exist "build\sniplite.exe" goto :dobuild
powershell -NoProfile -Command "$n=(Get-ChildItem 'src','res' -Recurse -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1).LastWriteTime; if((Get-Item 'build.bat').LastWriteTime -gt $n){$n=(Get-Item 'build.bat').LastWriteTime}; if((Get-Item 'build\sniplite.exe').LastWriteTime -ge $n){exit 0}else{exit 1}"
if errorlevel 1 goto :dobuild
echo [build] sources unchanged, using the existing build\sniplite.exe.
goto :run

:dobuild
echo [build] compiling sniplite...
echo         gcc prints nothing while it works: a first build takes about half a minute.
call build.bat
if errorlevel 1 (
  echo [error] build failed. see the messages above.
  echo [error] if sniplite is already running, exit it from its tray icon and run this again.
  pause
  exit /b 1
)

:run
echo [run] starting sniplite...
start "" "%~dp0build\sniplite.exe"
echo [run] started. Press Ctrl+8 to capture. This window closes in 3 seconds.
rem full path: w64devkit also ships a timeout.exe, which knows no /t
"%SystemRoot%\System32\timeout.exe" /t 3 >nul 2>nul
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
