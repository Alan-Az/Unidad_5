<#
.SYNOPSIS
    Exportación de Appliance Virtual (OVA/OVF) para Replicación Automatizada
    Tarea 5.3: Proyecto Integrador de Virtualización
.DESCRIPTION
    Exporta la máquina virtual o el conjunto de servicios integrados a formato estándar
    abierto OVA (Open Virtualization Appliance) para portabilidad entre hipervisores.
#>

[CmdletBinding()]
param (
    [string]$VMName = "U5-Tarea5.3-web",
    [string]$OutputDir = (Join-Path (Split-Path -Parent $PSScriptRoot) "appliances"),
    [string]$VBoxManagePath = "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe"
)

Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host " Tarea 5.3: Exportación de Plantilla / Appliance Virtual (OVA)   " -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan

if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
}

$outputFile = Join-Path $OutputDir "$VMName.ova"

if (Test-Path $VBoxManagePath) {
    Write-Host "Exportando máquina virtual '$VMName' a formato OVA en '$outputFile'..." -ForegroundColor Yellow
    
    # Detener la VM si está en ejecución y esperar estado 'poweroff' para garantizar consistencia del disco
    $vmInfo = & $VBoxManagePath showvminfo $VMName --machinereadable | Out-String
    if ($vmInfo -match 'VMState="running"') {
        Write-Host "Apagando VM '$VMName' ordenadamente..." -ForegroundColor Yellow
        & $VBoxManagePath controlvm $VMName acpipowerbutton 2>$null
        $elapsed = 0
        while ($elapsed -lt 60) {
            Start-Sleep -Seconds 2
            $elapsed += 2
            $stateInfo = & $VBoxManagePath showvminfo $VMName --machinereadable | Out-String
            if ($stateInfo -match 'VMState="poweroff"') { break }
        }
        $finalState = & $VBoxManagePath showvminfo $VMName --machinereadable | Out-String
        if ($finalState -notmatch 'VMState="poweroff"') {
            Write-Warning "El apagado ACPI excedió 60s; forzando poweroff..."
            & $VBoxManagePath controlvm $VMName poweroff 2>$null
            Start-Sleep -Seconds 2
        }
    }

    # Ejecutar exportación en formato OVF 2.0 / OVA empaquetado
    & $VBoxManagePath export $VMName `
        --output $outputFile `
        --ovf20 `
        --manifest `
        --vsys 0 `
        --product "Servidor Web HTTPS Integrador U5" `
        --vendor "IT Virtualizacion" `
        --version "1.0.0"

    if (Test-Path $outputFile) {
        $sizeMB = [math]::Round((Get-Item $outputFile).Length / 1MB, 2)
        Write-Host "`n[+] Appliance OVA generado exitosamente:" -ForegroundColor Green
        Write-Host "    Ubicación: $outputFile" -ForegroundColor Cyan
        Write-Host "    Tamaño: $sizeMB MB" -ForegroundColor Cyan
    } else {
        Write-Warning "No se pudo generar el archivo OVA. Verifique que la VM exista y esté apagada."
    }
} else {
    Write-Host "VBoxManage no encontrado en la ruta por defecto. Utilice exportación manual desde VirtualBox GUI o Hyper-V Export-VM."
}
