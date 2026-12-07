@echo off
rem One click: bring the newest official sniplite release into this tree and
rem merge it with the local changes (text wrapping, number captions, the run
rem and pack scripts). A backup branch is made first, and the local changes
rem are exported to patches\my-changes.patch so they exist as a readable file.
setlocal enabledelayedexpansion
cd /d "%~dp0"

call :toolchain
if errorlevel 1 exit /b 1

if exist ".git\MERGE_HEAD" goto :unfinished
if exist ".git\rebase-merge" goto :unfinished
if exist ".git\rebase-apply" goto :unfinished

git remote get-url upstream >nul 2>nul
if errorlevel 1 git remote add upstream https://github.com/MrTangLuyao/sniplite.git

echo [1/6] asking GitHub for the official tags...
git fetch upstream --tags --prune
if errorlevel 1 (
  echo [error] GitHub is not reachable. Try again later.
  pause
  exit /b 1
)

set "NEW="
for /f "delims=" %%t in ('git tag --list "v*" --sort=-v:refname') do if not defined NEW set "NEW=%%t"
if not defined NEW (
  echo [error] no official version tag was found.
  pause
  exit /b 1
)

rem the newest official tag this tree already contains
set "CUR="
for /f "delims=" %%t in ('git tag --list "v*" --sort=-v:refname') do (
  if not defined CUR (
    git merge-base --is-ancestor %%t HEAD
    if not errorlevel 1 set "CUR=%%t"
  )
)
if not defined CUR set "CUR=(none)"
echo        this tree is at %CUR%, the official release is %NEW%
if "%CUR%"=="%NEW%" goto :uptodate

rem Already merged in an earlier run?
git merge-base --is-ancestor %NEW% HEAD
if not errorlevel 1 goto :uptodate

set "DIRTY="
for /f "delims=" %%f in ('git status --porcelain') do if not defined DIRTY set "DIRTY=1"
if defined DIRTY (
  echo [2/6] saving the uncommitted work as a commit first...
  git add -A
  git commit -m "WIP before the official update" >nul
) else (
  echo [2/6] the tree is clean.
)

echo [3/6] keeping the current state as branch backup-last-good...
git branch -f backup-last-good HEAD

echo [4/6] merging official %NEW%...
git merge %NEW% --no-edit
if errorlevel 1 goto :conflict

echo [5/6] exporting the local changes to patches\my-changes.patch...
if not exist patches mkdir patches
git diff %NEW% HEAD > "patches\my-changes.patch"

echo [6/6] building...
rem a running sniplite keeps build\sniplite.exe open: close it first
taskkill /IM sniplite.exe /F >nul 2>nul
call build.bat
if errorlevel 1 (
  echo [error] the merge is in, but the build failed. See the messages above.
  echo [hint] if it says "Permission denied" on build\sniplite.exe, a sniplite
  echo        started as administrator is still open: exit it from its tray
  echo        icon, then run this script again.
  pause
  exit /b 1
)

echo.
echo [done] this tree is now official %NEW% with the local changes on top.
echo        Test it with 运行.bat.
echo        To go back to the state before this run: git reset --hard backup-last-good
pause
exit /b 0

:conflict
echo.
echo [error] the merge stopped: these files need a hand.
git diff --name-only --diff-filter=U
echo.
echo  Fix them, or hand that list to the AI and let it resolve them, then run:
echo      git add -A
echo      git commit
echo  To cancel the merge and stay as you were:
echo      git merge --abort
pause
exit /b 2

:uptodate
echo [done] nothing to bring in: the tree already has the official %NEW%.
pause
exit /b 0

:unfinished
echo [error] an unfinished merge or rebase is in the tree. Finish it first:
echo      git add -A ^&^& git commit
echo  or cancel it:
echo      git merge --abort
pause
exit /b 1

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
