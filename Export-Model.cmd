@echo off
setlocal
cd /d "%~dp0"
rem Optional first argument: full path to blender.exe.
set "BLENDER=%~1"
if not defined BLENDER if defined BLENDER_EXE set "BLENDER=%BLENDER_EXE%"
if not defined BLENDER for /f "delims=" %%B in ('where blender.exe 2^>nul') do if not defined BLENDER set "BLENDER=%%B"
if not defined BLENDER for /d %%D in ("%ProgramFiles%\Blender Foundation\Blender *") do if exist "%%~fD\blender.exe" set "BLENDER=%%~fD\blender.exe"
if not defined BLENDER (
  echo Blender not found. Run Export-Model.cmd "C:\path\to\blender.exe"
  pause
  exit /b 1
)
echo Exporting saved Formula23.blend using "%BLENDER%"
"%BLENDER%" -b "assets\Formula23.blend" --python-exit-code 1 --python "tools\export_live_mesh.py"
if errorlevel 1 (
  echo Export failed. Inspect the output before testing.
  pause
  exit /b 1
)
echo Export complete. Stop Play, let Rojo sync, then Play again.
pause
