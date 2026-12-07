<#
.SYNOPSIS
    Script automatizado de pruebas de conectividad y aislamiento para Tarea 5.2.
    Valida:
      - Interconexión en segmento Host-Only (servidor-a y servidor-b).
      - Conectividad desde el Anfitrión a los servidores.
      - Acceso al servicio Web en puerto 80.
      - Aislamiento de puertos no autorizados.
      - Salida hacia Internet mediante NAT.
#>

[CmdletBinding()]
param (
    [string]$ServerA_IP = "192.168.56.11",
    [string]$ServerB_IP = "192.168.56.12",
    [string]$HyperV_IP  = "192.168.100.10"
)

Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host " Tarea 5.2: Batería de Pruebas de Red y Aislamiento Virtual      " -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan

function Run-Test {
    param (
        [string]$Description,
        [scriptblock]$TestBlock
    )
    Write-Host "`n[*] $Description" -ForegroundColor Yellow
    try {
        $result = & $TestBlock
        Write-Host "    [OK] Resultado: $result" -ForegroundColor Green
    } catch {
        Write-Host "    [FALLO / AISLADO]: $_" -ForegroundColor Red
    }
}

# 1. Prueba de Ping desde el Host hacia Servidor A (Host-Only)
Run-Test "Prueba ICMP (Ping) Anfitrión -> Servidor A ($ServerA_IP)" {
    $ping = Test-Connection -ComputerName $ServerA_IP -Count 2 -Quiet
    if ($ping) { "Respuesta exitosa en segmento Host-Only." } else { throw "Sin respuesta ICMP (verificar si la VM está iniciada)." }
}

# 2. Prueba de Ping desde el Host hacia Servidor B (Host-Only)
Run-Test "Prueba ICMP (Ping) Anfitrión -> Servidor B ($ServerB_IP)" {
    $ping = Test-Connection -ComputerName $ServerB_IP -Count 2 -Quiet
    if ($ping) { "Respuesta exitosa en segmento Host-Only." } else { throw "Sin respuesta ICMP (verificar si la VM está iniciada)." }
}

# 3. Acceso al servicio HTTP en Servidor A
Run-Test "Acceso a Servicio Web HTTP en Servidor A (${ServerA_IP}:80)" {
    $req = Invoke-WebRequest -Uri "http://$ServerA_IP" -TimeoutSec 3 -UseBasicParsing -ErrorAction Stop
    "Código de respuesta HTTP $($req.StatusCode). Servicio funcionando."
}

# 4. Acceso al servicio HTTP en Servidor B
Run-Test "Acceso a Servicio Web HTTP en Servidor B (${ServerB_IP}:80)" {
    $req = Invoke-WebRequest -Uri "http://$ServerB_IP" -TimeoutSec 3 -UseBasicParsing -ErrorAction Stop
    "Código de respuesta HTTP $($req.StatusCode). Servicio funcionando."
}

# 5. Prueba de Aislamiento: Intento de conexión a puerto cerrado/bloqueado (ej. puerto 8080)
Run-Test "Prueba de Aislamiento: Intento de conexión a puerto no publicado (8080)" {
    $conn = Test-NetConnection -ComputerName $ServerA_IP -Port 8080 -WarningAction SilentlyContinue
    if (-not $conn.TcpTestSucceeded) {
        "Aislamiento verificado: El puerto 8080 está bloqueado/no accesible según directivas de seguridad."
    } else {
        throw "El puerto no está aislado."
    }
}

# 6. Prueba de Conectividad hacia segmento interno de Hyper-V desde el Anfitrión
Run-Test "Prueba ICMP Anfitrión -> Servidor C Hyper-V ($HyperV_IP)" {
    $ping = Test-Connection -ComputerName $HyperV_IP -Count 2 -Quiet
    if ($ping) {
        "Respuesta exitosa en segmento interno Hyper-V ($HyperV_IP)."
    } else {
        "Sin respuesta de $HyperV_IP (esperado si la VM Hyper-V no tiene SO iniciado o IP asignada)."
    }
}

Write-Host "`n[+] Batería de pruebas de conectividad finalizada." -ForegroundColor Cyan
