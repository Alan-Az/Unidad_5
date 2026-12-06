<#
.SYNOPSIS
    Despliegue automatizado de entorno virtualizado en Hyper-V (Segundo Hipervisor).
    Implementa:
      - Conmutador Interno (Host-Only) y Conmutador NAT.
      - Aprovisionamiento fino (Thin Provisioning VHDX dinámico).
      - Memoria Dinámica (Dynamic Memory / Ballooning).
      - Asignación dinámica de vCPU.
      - Compartición de archivos mediante Guest Service Interface.
.NOTES
    Requiere ejecución con permisos de Administrador en PowerShell.
#>

[CmdletBinding()]
param (
    [string]$VMName = "U5-Tarea5.2-servidor-c",
    [string]$VMPath = "C:\Hyper-V\VMs",
    [string]$VHDPath = "C:\Hyper-V\Disks",
    [int64]$DiskSizeBytes = 30GB,
    [string]$InternalSwitchName = "vSwitch-Internal-HostOnly",
    [string]$NatSwitchName = "vSwitch-NAT-External"
)

Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host " Tarea 5.2: Despliegue de Hyper-V con Redes y Recursos Dinámicos " -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan

# 1. Validar módulo de Hyper-V
if (-not (Get-Module -ListAvailable -Name Hyper-V)) {
    Write-Error "El módulo de Hyper-V no está disponible en este sistema."
    return
}

# Crear directorios de almacenamiento si no existen
if (-not (Test-Path $VMPath)) { New-Item -ItemType Directory -Path $VMPath -Force | Out-Null }
if (-not (Test-Path $VHDPath)) { New-Item -ItemType Directory -Path $VHDPath -Force | Out-Null }

# 2. Configurar Conmutadores Virtuales (vSwitches)
Write-Host "`n[1/5] Configurando Conmutadores Virtuales..." -ForegroundColor Yellow

# A) Conmutador Interno (Host-Only)
$intSwitch = Get-VMSwitch -Name $InternalSwitchName -ErrorAction SilentlyContinue
if (-not $intSwitch) {
    Write-Host "Creando conmutador interno: $InternalSwitchName"
    $intSwitch = New-VMSwitch -Name $InternalSwitchName -SwitchType Internal
} else {
    Write-Host "Conmutador interno existente: $InternalSwitchName"
}

# Asignar IP al adaptador del Anfitrión para el segmento Host-Only (192.168.100.1/24)
$hostAdapter = Get-NetAdapter -Name "vEthernet ($InternalSwitchName)" -ErrorAction SilentlyContinue
if ($hostAdapter) {
    $existingIp = Get-NetIPAddress -InterfaceAlias $hostAdapter.Name -AddressFamily IPv4 -ErrorAction SilentlyContinue
    if (-not $existingIp) {
        Write-Host "Asignando IP 192.168.100.1 al anfitrión en segmento interno..."
        New-NetIPAddress -InterfaceAlias $hostAdapter.Name -IPAddress "192.168.100.1" -PrefixLength 24 | Out-Null
    }
}

# B) Conmutador NAT (Permite salida a Internet sin puente directo al router físico)
$natSwitch = Get-VMSwitch -Name $NatSwitchName -ErrorAction SilentlyContinue
if (-not $natSwitch) {
    Write-Host "Creando conmutador NAT: $NatSwitchName"
    $natSwitch = New-VMSwitch -Name $NatSwitchName -SwitchType Internal
    $natAdapter = Get-NetAdapter -Name "vEthernet ($NatSwitchName)" -ErrorAction SilentlyContinue
    if ($natAdapter) {
        New-NetIPAddress -InterfaceAlias $natAdapter.Name -IPAddress "192.168.200.1" -PrefixLength 24 | Out-Null
        New-NetNat -Name "HyperV-NAT-Network" -InternalIPInterfaceAddressPrefix "192.168.200.0/24" -ErrorAction SilentlyContinue | Out-Null
    }
} else {
    Write-Host "Conmutador NAT existente: $NatSwitchName"
}

# 3. Creación de Disco Duro Virtual con Aprovisionamiento Fino (Thin Provisioning)
Write-Host "`n[2/5] Creando disco virtual VHDX con aprovisionamiento dinámico (Thin Provisioning)..." -ForegroundColor Yellow
$vhdFile = Join-Path $VHDPath "$VMName.vhdx"
if (-not (Test-Path $vhdFile)) {
    # -Dynamic garantiza que el archivo solo ocupe en disco físico lo que realmente se use (Aprovisionamiento Fino)
    New-VHD -Path $vhdFile -SizeBytes $DiskSizeBytes -Dynamic | Out-Null
    Write-Host "Disco VHDX dinámico creado en: $vhdFile (Tamaño máximo: $([math]::Round($DiskSizeBytes/1GB)) GB)" -ForegroundColor Green
} else {
    Write-Host "Disco VHDX existente en: $vhdFile"
}

# 4. Creación y Configuración de la Máquina Virtual
Write-Host "`n[3/5] Creando Máquina Virtual $VMName..." -ForegroundColor Yellow
$vm = Get-VM -Name $VMName -ErrorAction SilentlyContinue
if (-not $vm) {
    $vm = New-VM -Name $VMName -Generation 2 -MemoryStartupBytes 2GB -VHDPath $vhdFile -SwitchName $InternalSwitchName -Path $VMPath
    Write-Host "VM $VMName creada exitosamente." -ForegroundColor Green
} else {
    Write-Host "VM $VMName ya existe. Aplicando configuraciones de recursos..."
}

# 5. Ajuste Dinámico de Recursos Físicos (vCPU y Memoria RAM Dinámica / Ballooning)
Write-Host "`n[4/5] Configurando asignación dinámica de vCPU y Memoria RAM Dinámica..." -ForegroundColor Yellow

# vCPU: 2 procesadores virtuales con control de reserva y peso
Set-VMProcessor -VMName $VMName -Count 2 -Reserve 10 -Maximum 100

# Memoria RAM Dinámica (Dynamic Memory):
# Permite al hipervisor ajustar el uso de RAM del huésped según demanda en tiempo de ejecución
Set-VMMemory -VMName $VMName `
    -DynamicMemoryEnabled $true `
    -MinimumBytes 1GB `
    -StartupBytes 2GB `
    -MaximumBytes 4GB `
    -Buffer 20 `
    -Priority 50

# Agregar segundo adaptador de red para el conmutador NAT (Doble interfaz: Interna + NAT)
$adapters = Get-VMNetworkAdapter -VMName $VMName
if ($adapters.Count -lt 2) {
    Write-Host "Agregando segundo adaptador de red para salida NAT..."
    Add-VMNetworkAdapter -VMName $VMName -SwitchName $NatSwitchName
}

# Habilitar servicio de integración de intercambio de archivos (Guest Service Interface)
Write-Host "`n[5/5] Habilitando integración anfitrión-huésped (Compartición de archivos)..." -ForegroundColor Yellow
Enable-VMIntegrationService -VMName $VMName -Name "Guest Service Interface" -ErrorAction SilentlyContinue

Write-Host "`n[+] Configuración de Hyper-V completada con éxito." -ForegroundColor Green
Write-Host "Resumen de recursos asignados a ${VMName}:" -ForegroundColor Cyan
Get-VM -Name $VMName | Select-Object Name, State, CPUUsage, MemoryAssigned, Uptime | Format-Table -AutoSize
Get-VMNetworkAdapter -VMName $VMName | Select-Object SwitchName, IPAddresses, MacAddress | Format-Table -AutoSize
