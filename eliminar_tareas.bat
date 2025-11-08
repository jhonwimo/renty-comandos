@echo off
:: Elimina la tarea de apagar el PC a las 12:00 AM
SCHTASKS /DELETE /TN "ApagarPC_Medianoche" /F

:: Elimina la tarea de ejecutar stop_micros.bat a las 11:50 PM
SCHTASKS /DELETE /TN "StopMicros" /F

echo ✅ Se han eliminado las tareas programadas:
echo    - ApagarPC_Medianoche
echo    - StopMicros_2350
pause
