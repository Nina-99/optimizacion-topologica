@echo off
cd /d "%~dp0"
echo Ejecutando build_exe.bat y guardando el log...
call "%~dp0build_exe.bat" > "%~dp0build_exe.log" 2>&1
echo.
echo Codigo de salida: %errorlevel%
echo Log: %~dp0build_exe.log
echo.
type "%~dp0build_exe.log"
pause
