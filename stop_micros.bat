@echo off
REM Escalar todos los deployments a 0 réplicas

powershell.exe -WindowStyle Hidden -NoProfile -Command "kubectl get deployments -n wshome -o name | ForEach-Object { kubectl scale $_ -n wshome --replicas=0 }"

pause

exit /b %ERRORLEVEL%