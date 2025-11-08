@echo off
REM Ruta del script VBS
set SCRIPT_VBS=D:\wshome\scripts-python\ejecutar_swhome.vbs

REM Nombre de la tarea
set TASK_NAME=EjecutarWshomeServicio

REM Crear tarea programada para ejecutarse al iniciar Windows, como SYSTEM
schtasks /create /tn "%TASK_NAME%" /tr "wscript.exe \"%SCRIPT_VBS%\"" /sc onstart /ru SYSTEM /rl highest /f

echo Tarea creada correctamente.
pause
