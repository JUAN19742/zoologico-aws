# ==============================================================================
# SCRIPT DE ACTUALIZACIÓN DESDE GITHUB (USADO EN AWS SYSTEMS MANAGER RUN COMMAND)
# ==============================================================================

param(
    [string]$RepoUrl = "https://github.com/TU_USUARIO/zoologico-aws-ci-cd/archive/refs/heads/main.zip",
    [string]$DestinationPath = "C:\inetpub\wwwroot\zoologico"
)

$ErrorActionPreference = "Stop"
$tempZip = "$env:TEMP\repo_latest.zip"
$tempExtract = "$env:TEMP\repo_extracted"

Write-Host "==> [AWS SSM] Descargando última versión del código desde GitHub..." -ForegroundColor Yellow
Invoke-WebRequest -Uri $RepoUrl -OutFile $tempZip

Write-Host "==> [AWS SSM] Extrayendo paquete ZIP..." -ForegroundColor Yellow
if (Test-Path $tempExtract) { Remove-Item $tempExtract -Recurse -Force }
Expand-Archive -Path $tempZip -DestinationPath $tempExtract -Force

$extractedFolder = Get-ChildItem -Path $tempExtract | Select-Object -First 1

Write-Host "==> [AWS SSM] Reemplazando archivos en directorio IIS ($DestinationPath)..." -ForegroundColor Yellow
if (-not (Test-Path $DestinationPath)) { New-Item -Path $DestinationPath -ItemType Directory -Force }

Copy-Item -Path "$($extractedFolder.FullName)\*" -Destination $DestinationPath -Recurse -Force

Write-Host "==> [AWS SSM] Reiniciando servicio web IIS..." -ForegroundColor Yellow
iisreset /noforce

Write-Host "==> [AWS SSM] ¡Sitio actualizado y reiniciado exitosamente!" -ForegroundColor Green
