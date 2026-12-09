# ===============================
# Configuración
# ===============================
$namespace = "wshome"
$imageName = "notificaciones-java"
$imageTag = "v2.0"
$dockerContext = "D:\renty\renty-notificaciones\target"
$repoNotificaciones= "D:\renty\renty-notificaciones"
$replicas = 1
$deploymentKeyword = "notificaciones-java"

# ===============================
# Función para detectar deployment
# ===============================
function Get-DeploymentByKeyword($namespace, $keyword) {
    # Obtener todos los deployments como array
    $deploymentsRaw = kubectl get deployments -n $namespace -o jsonpath="{.items[*].metadata.name}"
    $deployments = $deploymentsRaw -split ' '  # Separar por espacios

    foreach ($dep in $deployments) {
        if ($dep -eq $keyword) {  # Coincidencia exacta
            return $dep
        }
    }
    return $null
}

# ===============================
# 1️⃣ Detectar deployment de notificaciones-java
# ===============================
$deploymentName = Get-DeploymentByKeyword $namespace $deploymentKeyword
if (-not $deploymentName) {
    Write-Host "❌ No se encontró ningún deployment con la palabra '$deploymentKeyword' en el namespace $namespace"
    exit 1
}

Write-Host "Deployment detectado: $deploymentName"

# ===============================
# 2️⃣ Escalar solo notificaciones-java a 0
# ===============================
Write-Host "Escalando deployment '$deploymentName' a 0..."
kubectl scale deployment/$deploymentName -n $namespace --replicas=0
Start-Sleep -Seconds 5

# ===============================
# 3️⃣ Actualizar repositorio con git pull
# ===============================
Write-Host "Actualizando repositorio con git pull..."
try {
    Push-Location $repoNotificaciones
    git pull
    Pop-Location
} catch {
    Write-Host "❌ Error al ejecutar git pull"
    exit 1
}

# ===============================
# 4️⃣ Compilar el proyecto con Maven
# ===============================
Write-Host "Compilando el proyecto con Maven..."
try {
    Push-Location $repoNotificaciones
    mvn clean install
    Pop-Location
} catch {
    Write-Host "❌ Error al compilar el proyecto Maven"
    exit 1
}

# ===============================
# 5️⃣ Construir la nueva imagen Docker
# ===============================
Write-Host "Construyendo la imagen Docker..."
try {
    docker build -t "${imageName}:${imageTag}" $dockerContext
} catch {
    Write-Host "❌ Error al construir la imagen Docker"
    exit 1
}

# ===============================
# 6️⃣ Actualizar el deployment con la nueva imagen
# ===============================
Write-Host "Actualizando deployment '$deploymentName' con la nueva imagen..."
kubectl set image deployment/$deploymentName "${deploymentName}=${imageName}:${imageTag}" -n $namespace

# ===============================
# 7️⃣ Escalar solo notificaciones-java a la cantidad deseada
# ===============================
Write-Host "Escalando deployment '$deploymentName' a $replicas..."
kubectl scale deployment/$deploymentName -n $namespace --replicas=$replicas

# ===============================
# 8️⃣ Esperar a que el deployment esté listo
# ===============================
Write-Host "Esperando a que los pods del deployment '$deploymentName' estén listos..."
kubectl rollout status deployment/$deploymentName -n $namespace

Write-Host "✅ Actualización completa de '$deploymentName'."
exit 0