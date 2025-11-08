@echo off
:: Ejecuta stop_micros.bat
call "D:\wshome\stop_micros.bat"


:: ----------------------------------------
:: 2. Detener contenedor evolution_api si está corriendo
:: ----------------------------------------
echo Deteniendo contenedor evolution_api...
docker stop evolution_api
docker stop postgres

:: Espera 10 minutos (600 segundos)
timeout /t 600 /nobreak >nul


taskkill /IM "Rancher Desktop.exe" /F


:: Apaga el PC forzando cierre de apps
shutdown -s -f -t 0
