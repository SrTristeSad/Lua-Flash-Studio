@echo off
setlocal
cd /d "%~dp0"
set "LOVE_EXE="
if exist "%ProgramFiles%\LOVE\love.exe" set "LOVE_EXE=%ProgramFiles%\LOVE\love.exe"
if not defined LOVE_EXE if exist "%ProgramFiles(x86)%\LOVE\love.exe" set "LOVE_EXE=%ProgramFiles(x86)%\LOVE\love.exe"
if not defined LOVE_EXE for /f "delims=" %%I in ('where love.exe 2^>nul') do if not defined LOVE_EXE set "LOVE_EXE=%%I"
if not defined LOVE_EXE (
  echo Instale o LOVE 11.5: https://love2d.org/
  pause
  exit /b 1
)
"%LOVE_EXE%" . --alpha-demo %*
exit /b %errorlevel%
