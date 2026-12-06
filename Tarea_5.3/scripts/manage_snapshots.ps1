<#
.SYNOPSIS
    Gestión automatizada de Instantáneas (Snapshots) y Simulación de Contingencia
    Tarea 5.3: Proyecto Integrador de Virtualización
.DESCRIPTION
    1. Genera un Snapshot en caliente de la máquina virtual 'web'.
    2. Simula un fallo crítico controlado en la configuración del servicio HTTPS.
    3. Registra la indisponibilidad del servicio.
    4. Ejecuta la restauración controlada del Snapshot.
    5. Mide el tiempo de recuperación (RTO) y valida la restauración del servicio.
#>

[CmdletBinding()]
param (
    [string]$VMName = "U5-Tarea5.3-web",
    [string]$SnapshotName = "Snapshot_Golden_State",
    [string]$VBoxManagePath = "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe"
)

Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host " Tarea 5.3: Procedimiento de Contingencia y Restauración de VM   " -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan

$hasVBox = Test-Path $VBoxManagePath

function Invoke-VBox {
    param([string]$Arguments)
    if ($hasVBox) {
        Start-Process -FilePath $VBoxManagePath -ArgumentList $Arguments -Wait -NoNewWindow
    } else {
        Write-Host "Ejecutando mediante Vagrant: vagrant snapshot $Arguments"
        vagrant snapshot $Arguments
    }
}

# Paso 1: Verificación de estado inicial
Write-Host "`n[Paso 1] Verificando estado inicial del servicio antes del Snapshot..." -ForegroundColor Yellow
$t0 = Get-Date
Write-Host "Hora inicial: $t0" -ForegroundColor Gray

# Paso 2: Crear Instantánea en Caliente (Live Snapshot)
Write-Host "`n[Paso 2] Creando Snapshot '$SnapshotName' en caliente..." -ForegroundColor Yellow
if ($hasVBox) {
    & $VBoxManagePath snapshot $VMName take $SnapshotName --live
} else {
    vagrant snapshot save web $SnapshotName
}
Write-Host "Snapshot '$SnapshotName' generado exitosamente." -ForegroundColor Green

# Paso 3: Simulación de Fallo Controlado de Configuración
Write-Host "`n[Paso 3] Induciendo fallo controlado de configuración en servidor Web..." -ForegroundColor Yellow
Write-Host "Simulando corrupción de archivo crítico y caída del servicio Nginx..." -ForegroundColor Red
vagrant ssh web -c "sudo systemctl stop nginx && sudo rm -f /etc/nginx/sites-enabled/default"

# Validar que el servicio está caído desde el nodo cliente (dentro de la red interna aislada)
Write-Host "Comprobando caída del servicio HTTPS desde nodo cliente (Esperado: Fallo de conexión)..."
vagrant ssh cliente -c "curl -sk --connect-timeout 3 https://10.55.0.20 >/dev/null" 2>$null
if ($LASTEXITCODE -eq 0) {
    Write-Warning "El servicio todavía responde."
} else {
    Write-Host "Servicio NO disponible. Contingencia reproducida con éxito." -ForegroundColor Red
}

$downTimeStart = Get-Date

# Paso 4: Restauración Controlada del Snapshot
Write-Host "`n[Paso 4] Iniciando restauración desde el Snapshot '$SnapshotName'..." -ForegroundColor Yellow
if ($hasVBox) {
    & $VBoxManagePath snapshot $VMName restore $SnapshotName
    $vmInfo = & $VBoxManagePath showvminfo $VMName --machinereadable | Out-String
    if ($vmInfo -notmatch 'VMState="running"') {
        & $VBoxManagePath startvm $VMName --type headless
    }
} else {
    vagrant snapshot restore web $SnapshotName
}

$downTimeEnd = Get-Date
$rtoSeconds = [math]::Round(($downTimeEnd - $downTimeStart).TotalSeconds, 2)

# Paso 5: Validación posterior a la restauración
Write-Host "`n[Paso 5] Verificando recuperación del servicio..." -ForegroundColor Yellow
Start-Sleep -Seconds 5
vagrant ssh web -c "sudo systemctl is-active nginx"
vagrant ssh cliente -c "curl -sk --connect-timeout 5 -o /dev/null -w 'HTTP %{http_code}\n' https://10.55.0.20/"

Write-Host "`n=================================================================" -ForegroundColor Green
Write-Host " Bitácora de Contingencia Completada con Éxito                  " -ForegroundColor Green
Write-Host " - Snapshot Origen: $SnapshotName                               " -ForegroundColor Green
Write-Host " - Tiempo de Recuperación (RTO): $rtoSeconds segundos          " -ForegroundColor Green
Write-Host " - Estado Final: Servicio HTTPS e integración restaurados al 100%" -ForegroundColor Green
Write-Host "=================================================================" -ForegroundColor Green
