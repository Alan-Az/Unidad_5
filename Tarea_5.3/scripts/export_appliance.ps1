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
    [string]$OutputDir = "C:\Dev\Rriojas\Unidad_5\Tarea_5.3\appliances",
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
    
    # Detener la VM si está en ejecución para garantizar consistencia del disco exportado
    & $VBoxManagePath controlvm $VMName acpipowerbutton 2>$null
    Start-Sleep -Seconds 3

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
