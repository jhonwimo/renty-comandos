@echo off
setlocal

:: Carpeta y nombre del log
set "LOG=D:\renty\renty-comandos\logs\shutdown_%DATE:~-4%%DATE:~3,2%%DATE:~0,2%_%TIME:~0,2%%TIME:~3,2%%TIME:~6,2%.log"
set "LOG=%LOG: =0%"

echo ============================================================ > "%LOG%"
echo Inicio: %DATE% %TIME% >> "%LOG%"
echo ============================================================ >> "%LOG%"

:: ----------------------------------------
:: 1. Ejecutar stop_micros.bat
:: ----------------------------------------
echo. >> "%LOG%"
echo [1] Ejecutando stop_micros.bat... >> "%LOG%"

call "D:\renty\renty-comandos\stop_micros.bat" >> "%LOG%" 2>&1

echo Codigo retorno: %ERRORLEVEL% >> "%LOG%"

if errorlevel 1 (
    echo ERROR ejecutando stop_micros.bat >> "%LOG%"
    echo Error al ejecutar stop_micros.bat
    pause
    exit /b 1
)

:: ----------------------------------------
:: 2. Detener contenedores Docker
:: ----------------------------------------
echo. >> "%LOG%"
echo [2] Deteniendo contenedores Docker... >> "%LOG%"

docker stop evolution_api >> "%LOG%" 2>&1
echo evolution_api ERRORLEVEL=%ERRORLEVEL% >> "%LOG%"

docker stop evolution_postgres >> "%LOG%" 2>&1
echo evolution_postgres ERRORLEVEL=%ERRORLEVEL% >> "%LOG%"

timeout /t 3 /nobreak >> "%LOG%" 2>&1

:: ----------------------------------------
:: 3. Esperar 10 minutos
:: ----------------------------------------
echo. >> "%LOG%"
echo [3] Esperando 3 minutos... >> "%LOG%"



:: ----------------------------------------
:: 4. Cerrar Rancher Desktop
:: ----------------------------------------
echo. >> "%LOG%"
echo [4] Cerrando Rancher Desktop... >> "%LOG%"

taskkill /IM "Rancher Desktop.exe" /F >> "%LOG%" 2>&1
echo Rancher ERRORLEVEL=%ERRORLEVEL% >> "%LOG%"

:: ----------------------------------------
:: 5. Apagar el equipo
:: ----------------------------------------
echo. >> "%LOG%"
echo [5] Apagando el equipo... >> "%LOG%"
echo Fin: %DATE% %TIME% >> "%LOG%"

shutdown -s -f -t 0 >> "%LOG%" 2>&1