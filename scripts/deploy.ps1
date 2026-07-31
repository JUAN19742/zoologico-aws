# ==============================================================================
# SCRIPT DE DESPLIEGUE AUTOMATIZADO PARA IIS EN WINDOWS SERVER (AWS SYSTEMS MANAGER)
# Taller Práctico: Página Web Zoológico EcoReserva
# ==============================================================================

param(
    [string]$SiteName = "ZoologicoEcoReserva",
    [string]$DestinationPath = "C:\inetpub\wwwroot\zoologico",
    [string]$Port = "80"
)

$ErrorActionPreference = "Stop"

Write-Host "==========================================================" -ForegroundColor Green
Write-Host "   INICIANDO DESPLIEGUE DE PAGINA WEB EN IIS (AWS CI/CD)   " -ForegroundColor Green
Write-Host "==========================================================" -ForegroundColor Green

# 1. Verificar si el rol de IIS está instalado
Write-Host "[1/6] Verificando instalación de IIS (Web-Server)..." -ForegroundColor Yellow
$iisInstalled = Get-WindowsFeature -Name Web-Server
if (-not $iisInstalled.Installed) {
    Write-Host "IIS no está instalado. Instalando servicio Web-Server..." -ForegroundColor Cyan
    Install-WindowsFeature -Name Web-Server -IncludeManagementTools
} else {
    Write-Host "IIS está instalado y listo." -ForegroundColor Green
}

Import-Module WebAdministration

# 2. Preparar Directorio de Publicación
Write-Host "[2/6] Preparando la carpeta de destino ($DestinationPath)..." -ForegroundColor Yellow
if (-not (Test-Path -Path $DestinationPath)) {
    New-Item -Path $DestinationPath -ItemType Directory -Force | Out-Null
    Write-Host "Carpeta de publicación creada." -ForegroundColor Green
}

# 3. Respaldo de la versión anterior (Backup)
$backupPath = "C:\inetpub\backups\zoologico_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
Write-Host "[3/6] Realizando copia de seguridad previa en $backupPath..." -ForegroundColor Yellow
if (Get-ChildItem -Path $DestinationPath | Where-Object { $_.Name -ne "backups" }) {
    New-Item -Path $backupPath -ItemType Directory -Force | Out-Null
    Copy-Item -Path "$DestinationPath\*" -Destination $backupPath -Recurse -Force
    Write-Host "Copia de seguridad guardada con éxito." -ForegroundColor Green
}

# 4. Detener temporalmente el sitio de IIS para reemplazar archivos sin bloqueos
Write-Host "[4/6] Deteniendo el servicio web para actualización de archivos..." -ForegroundColor Yellow
Stop-Service -Name W3SVC -Force -ErrorAction SilentlyContinue

# Copiar nuevos archivos desde el directorio actual al directorio de IIS
Write-Host "Actualizando contenido web..." -ForegroundColor Cyan
$sourceDir = $PSScriptRoot | Split-Path -Parent

Copy-Item -Path "$sourceDir\index.html" -Destination "$DestinationPath\index.html" -Force
if (Test-Path "$sourceDir\css") { Copy-Item -Path "$sourceDir\css" -Destination $DestinationPath -Recurse -Force }
if (Test-Path "$sourceDir\js") { Copy-Item -Path "$sourceDir\js" -Destination $DestinationPath -Recurse -Force }

# 5. Configurar Sitio en IIS y Ajustar Permisos de Carpeta
Write-Host "[5/6] Configurando sitio web en IIS Manager..." -ForegroundColor Yellow

# Verificar si el sitio existe, si no, crearlo
$site = Get-Website | Where-Object { $_.Name -eq $SiteName }
if (-not $site) {
    Write-Host "Creando nuevo Sitio Web IIS '$SiteName' en puerto $Port..." -ForegroundColor Cyan
    New-Website -Name $SiteName -Port $Port -PhysicalPath $DestinationPath -Force
} else {
    Write-Host "El Sitio Web '$SiteName' ya existe. Actualizando la ruta física..." -ForegroundColor Cyan
    Set-ItemProperty "IIS:\Sites\$SiteName" -Name physicalPath -Value $DestinationPath
}

# Conceder permisos de lectura a IIS_IUSRS
Write-Host "Aplicando permisos ACL para IIS_IUSRS..." -ForegroundColor Cyan
$acl = Get-Acl $DestinationPath
$accessRule = New-Object System.Security.AccessControl.FileSystemAccessRule("IIS_IUSRS", "FullControl", "ContainerInherit,ObjectInherit", "None", "Allow")
$acl.SetAccessRule($accessRule)
Set-Acl $DestinationPath $acl

# 6. Reiniciar Servicio Web IIS (iisreset)
Write-Host "[6/6] Reiniciando servicio web IIS..." -ForegroundColor Yellow
Start-Service -Name W3SVC
iisreset /noforce

Write-Host "==========================================================" -ForegroundColor Green
Write-Host "  ¡DESPLIEGUE COMPLETADO CON ÉXITO EN IIS SERVIDOR WEB!   " -ForegroundColor Green
Write-Host "==========================================================" -ForegroundColor Green
