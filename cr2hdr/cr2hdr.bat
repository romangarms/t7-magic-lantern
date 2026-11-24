@echo off
rem Drag and drop dual ISO .CR2 files onto this file. A .DNG is written next to each one.
rem Needs the one-time WSL setup first: bash cr2hdr/setup-wsl.sh
if "%~1"=="" (
  echo Drag one or more .CR2 files onto cr2hdr.bat
  pause
  exit /b
)
:loop
if "%~1"=="" goto done
echo.
echo ==== %~nx1 ====
wsl.exe --cd "%~dp1." ~/cr2hdr/cr2hdr.sh "%~nx1"
shift
goto loop
:done
echo.
echo All done.
pause
