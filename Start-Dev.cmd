@echo off
setlocal
cd /d "%~dp0"
where rojo >nul 2>&1
if errorlevel 1 (
  echo Rojo CLI not found. Install Rojo 7 and reopen this window.
  pause
  exit /b 1
)
if not exist ".local" mkdir ".local"
if not exist ".local\Breakwater-Dev.rbxlx" (
  copy /Y "dist\Formula-BreakwaterGP-v2.7.0.rbxlx" ".local\Breakwater-Dev.rbxlx" >nul
  if errorlevel 1 (
    echo Could not prepare the v2.7 development place.
    pause
    exit /b 1
  )
)
echo Development place: %CD%\.local\Breakwater-Dev.rbxlx
echo Open it in Studio, then Rojo - Connect - localhost:34872.
echo Leave this window open while developing.
rojo serve default.project.json
if errorlevel 1 pause
