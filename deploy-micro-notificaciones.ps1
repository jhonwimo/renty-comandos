
# ===============================
# Configuración
# ===============================
$namespace = "wshome"
$imageName = "notificaciones-java"
$imageTag = "v2.0"
$dockerContext = "D:\renty\renty-notificaciones\target"
$repoNotificaciones = "D:\renty\renty-notificaciones"
$replicas = 1
$deploymentKeyword = "notificaciones-java"

# ===============================
# Función para detectar deployment
# ===============================
function Get-DeploymentByKeyword($namespace, $keyword) {

    $deploymentsRaw = kubectl get deployments -n $namespace -o jsonpath="{.items[*].metadata.name}"
    $deployments = $deploymentsRaw -split ' '

    foreach ($dep in $deployments) {
        if ($dep -eq $keyword) {
            return $dep
        }
    }

    return $null
}

# ===============================
# 1. Detectar deployment
# ===============================
$deploymentName = Get-DeploymentByKeyword $namespace $deploymentKeyword

if (-not $deploymentName) {
    Write-Host "No se encontró ningún deployment con la palabra '$deploymentKeyword' en el namespace $namespace"
    exit 1
}

Write-Host "Deployment detectado: $deploymentName"

# ===============================
# 2. Escalar a 0
# ===============================
Write-Host "Escalando deployment '$deploymentName' a 0..."

kubectl scale deployment/$deploymentName -n $namespace --replicas=0

Start-Sleep -Seconds 5

# ===============================
# 3. Actualizar repositorio
# ===============================
Write-Host "Actualizando repositorio con git pull..."

try {
    Push-Location $repoNotificaciones
    git pull
    Pop-Location
}
catch {
    Write-Host "Error al ejecutar git pull"
    exit 1
}

# ===============================
# 4. Compilar Maven
# ===============================
Write-Host "Compilando el proyecto con Maven..."

try {
    Push-Location $repoNotificaciones
    mvn clean install
    Pop-Location
}
catch {
    Write-Host "Error al compilar el proyecto Maven"
    exit 1
}

# ===============================
# 5. Construir imagen Docker
# ===============================
Write-Host "Construyendo la imagen Docker..."

try {
    docker build -t "${imageName}:${imageTag}" $dockerContext
}
catch {
    Write-Host "Error al construir la imagen Docker"
    exit 1
}

# ===============================
# 6. IMPORTAR IMAGEN A KIRI
# ===============================
Write-Host "Comprobando si Kiri está disponible..."

$currentContext = kubectl config current-context 2>$null

if ($LASTEXITCODE -eq 0 -and $currentContext -eq "kiri") {

    # Buscar contenedor K3s de Docker Desktop
    $k3sContainer = docker ps --filter "ancestor=rancher/k3s:v1.37.1-k3s1" --format "{{.ID}}" |
        Select-Object -First 1

    if ($k3sContainer) {

        Write-Host "Kiri encontrado. Importando imagen..."

        $tarFile = Join-Path $env:TEMP "$imageName-$imageTag.tar"
        $containerTar = "/tmp/$imageName-$imageTag.tar"

        # Guardar imagen Docker
        docker save -o $tarFile "${imageName}:${imageTag}"

        if ($LASTEXITCODE -ne 0) {
            Write-Host "Error guardando imagen"
            exit 1
        }

        # Copiar imagen al contenedor K3s
        docker cp $tarFile "${k3sContainer}:$containerTar"

        if ($LASTEXITCODE -ne 0) {
            Write-Host "Error copiando imagen a Kiri"
            exit 1
        }

        # Importar imagen en containerd
        docker exec $k3sContainer ctr -n k8s.io images import $containerTar

        if ($LASTEXITCODE -ne 0) {
            Write-Host "Error importando imagen en Kiri"
            exit 1
        }

        # Verificar imagen importada
        docker exec $k3sContainer ctr -n k8s.io images list |
            Select-String $imageName

        # Eliminar archivos temporales
        docker exec $k3sContainer rm $containerTar

        Remove-Item $tarFile -ErrorAction SilentlyContinue

        Write-Host "Imagen importada correctamente en Kiri."

    }
    else {
        Write-Host "No se encontró el contenedor K3s. Se omite la importación."
    }

}
else {
    Write-Host "Kiri no está activo como contexto. Se omite la importación."
}

# ===============================
# 7. Actualizar imagen del deployment
# ===============================
Write-Host "Actualizando deployment '$deploymentName' con la nueva imagen..."

kubectl set image deployment/$deploymentName "${deploymentName}=${imageName}:${imageTag}" -n $namespace

# ===============================
# 8. Escalar deployment
# ===============================
Write-Host "Escalando deployment '$deploymentName' a $replicas..."

kubectl scale deployment/$deploymentName -n $namespace --replicas=$replicas

# ===============================
# 9. Esperar despliegue
# ===============================
Write-Host "Esperando a que los pods del deployment '$deploymentName' estén listos..."

kubectl rollout status deployment/$deploymentName -n $namespace

Write-Host "Actualización completa de '$deploymentName'."

exit 0
