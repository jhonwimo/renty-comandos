3146030@echo off
REM Escalar todos los deployments a 1 réplica en segundo plano

powershell.exe -WindowStyle Hidden -NoProfile -Command "kubectl get deployments -n wshome -o name | ForEach-Object { kubectl scale $_ -n wshome --replicas=0 }"
exit
109