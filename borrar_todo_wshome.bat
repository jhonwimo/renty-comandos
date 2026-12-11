@echo off
setlocal EnableExtensions

REM ELIMINA TODOS LOS RECURSOS DEL NAMESPACE wshome Y LOS PV QUE LE PERTENECEN.
REM ADVERTENCIA: tambien elimina PVC de RabbitMQ/Redis. Los datos respaldados por
REM volumenes con reclaimPolicy=Delete pueden borrarse de forma permanente.
REM No elimina contenedores ni volumenes Docker.

set "NAMESPACE=wshome"
set "PVLIST=%TEMP%\pv_wshome_%RANDOM%.txt"

echo.
echo ============================================================
echo  ADVERTENCIA: LIMPIEZA DE KUBERNETES
echo ============================================================
echo Se eliminara TODO el namespace %NAMESPACE%:
echo - Deployments, StatefulSets, Pods y Services
echo - PVC (incluidos RabbitMQ y Redis)
echo - ConfigMaps, Secrets, Jobs y demas recursos del namespace
echo.
echo Tambien se eliminaran los PersistentVolumes cuyo claim
echo pertenezca a %NAMESPACE%.
echo.
echo Los volumenes con politica Delete pueden perder sus datos.
echo Esta operacion NO se puede deshacer.
echo ============================================================
echo.
set /p "CONFIRM=Escribe BORRAR para continuar: "
if /I not "%CONFIRM%"=="BORRAR" (
    echo Operacion cancelada. No se realizaron cambios.
    exit /b 0
)

where kubectl >nul 2>&1
if errorlevel 1 (
    echo ERROR: kubectl no esta instalado o no esta en PATH.
    exit /b 1
)

kubectl get namespace %NAMESPACE% >nul 2>&1
if errorlevel 1 (
    echo El namespace %NAMESPACE% no existe. No hay recursos namespaced que borrar.
    exit /b 0
)

echo.
echo [1/3] Guardando la lista de PV asociados a %NAMESPACE%...
powershell -NoProfile -ExecutionPolicy Bypass -Command "$j = kubectl get pv -o json | ConvertFrom-Json; if ($LASTEXITCODE -ne 0) { exit 1 }; $j.items | Where-Object { $_.spec.claimRef.namespace -eq '%NAMESPACE%' } | ForEach-Object { $_.metadata.name }" > "%PVLIST%"
if errorlevel 1 (
    echo ERROR: no se pudo consultar la lista de PV. Se cancela para evitar una limpieza incompleta.
    del "%PVLIST%" >nul 2>&1
    exit /b 1
)

echo.
echo [2/3] Eliminando el namespace %NAMESPACE% y todos sus recursos...
kubectl delete namespace %NAMESPACE% --wait=true
if errorlevel 1 (
    echo ERROR: no se pudo eliminar el namespace. Revisa el estado con kubectl get namespace.
    del "%PVLIST%" >nul 2>&1
    exit /b 1
)

echo.
echo [3/3] Eliminando los PV que estaban asociados a %NAMESPACE%...
for /f "usebackq delims=" %%V in ("%PVLIST%") do (
    echo Eliminando PV: %%V
    kubectl delete pv %%V --ignore-not-found
)
del "%PVLIST%" >nul 2>&1

echo.
echo Limpieza finalizada.
echo Verifica los recursos restantes con:
echo   kubectl get namespaces
echo   kubectl get pv
echo.
echo Nota: no se han eliminado contenedores ni volumenes Docker.
echo Si necesitas borrarlos tambien, debe hacerse por separado con Docker.
exit /b 0
