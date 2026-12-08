@echo off
setlocal
cd /d "%~dp0"
if exist "%ProgramFiles%\LOVE\love.exe" (
  "%ProgramFiles%\LOVE\love.exe" . --editor %*
  exit /b %errorlevel%
)
if exist "%ProgramFiles(x86)%\LOVE\love.exe" (
  "%ProgramFiles(x86)%\LOVE\love.exe" . --editor %*
  exit /b %errorlevel%
)
where love.exe >nul 2>nul
if not errorlevel 1 (
  love.exe . --editor %*
  exit /b %errorlevel%
)
echo Instale o LOVE 11.5: https://love2d.org/
pause
