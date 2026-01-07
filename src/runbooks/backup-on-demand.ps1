<#
.SYNOPSIS
    Ejecuta una copia de seguridad bajo demanda (Ad-hoc) para una carga de trabajo protegida en Azure.
    
.DESCRIPTION
    Este script se utiliza para generar un punto de recuperación inmediato fuera de la programación habitual.
    Es ideal para integrarse en pipelines de CI/CD (antes de un despliegue) o ejecutarse manualmente antes de cambios críticos.
    Soporta cargas de trabajo SQL Server en Azure VM y Azure Files.
    
    La retención de este backup específico se define por parámetro (por defecto 30 días), 
    independientemente de la política de backup asignada.

.PARAMETER VaultName
    Nombre del Recovery Services Vault.
.PARAMETER ResourceGroupName
    Grupo de recursos del Vault.
.PARAMETER ContainerName
    Nombre del contenedor (Nombre de la VM para SQL, o Storage Account para Files).
.PARAMETER ItemName
    Nombre del ítem a respaldar (Nombre de la DB o "AzureFileShare").
.PARAMETER WorkloadType
    Tipo de carga: "MSSQL" o "AzureFiles".
.PARAMETER RetentionDays
    Días que se conservará este backup específico. Default: 30.
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$VaultName = "RSV-EduX-Prod-EUS2",

    [Parameter(Mandatory=$true)]
    [string]$ResourceGroupName = "RG-EduX-Backup-EUS2",

    [Parameter(Mandatory=$true)]
    [string]$ContainerName, # Ej: VM-SQL-Matriculas-01

    [Parameter(Mandatory=$true)]
    [string]$ItemName,      # Ej: MatriculasDB

    [Parameter(Mandatory=$true)]
    [ValidateSet("MSSQL", "AzureFiles")]
    [string]$WorkloadType = "MSSQL",

    [int]$RetentionDays = 30
)

$ErrorActionPreference = "Stop"

try {
    Write-Output ":: Iniciando protocolo de Backup Bajo Demanda..."
    
    # 1. Autenticación
    Write-Output ":: Autenticando..."
    Connect-AzAccount -Identity | Out-Null

    # 2. Contexto del Vault
    $vault = Get-AzRecoveryServicesVault -Name $VaultName -ResourceGroupName $ResourceGroupName
    Set-AzRecoveryServicesVaultContext -Vault $vault

    # 3. Identificar el Contenedor y el Item
    Write-Output ":: Buscando ítem: $ItemName en contenedor: $ContainerName ($WorkloadType)"
    
    # Mapeo de tipos de contenedor según el workload
    $containerType = if ($WorkloadType -eq "MSSQL") { "AzureVMAppContainer" } else { "AzureStorage" }

    $containerObj = Get-AzRecoveryServicesBackupContainer -ContainerType $containerType -FriendlyName $ContainerName
    
    if (-not $containerObj) { throw "Contenedor no encontrado." }

    $itemObj = Get-AzRecoveryServicesBackupItem -Container $containerObj -WorkloadType $WorkloadType -Name $ItemName

    if (-not $itemObj) { throw "Ítem de backup no encontrado." }

    # 4. Calcular fecha de expiración
    $expiryDate = (Get-Date).AddDays($RetentionDays).ToUniversalTime()
    Write-Output ":: Este backup se retendrá hasta: $expiryDate (UTC)"

    # 5. Ejecutar Backup
    Write-Output ":: Disparando Backup..."
    
    $backupJob = Backup-AzRecoveryServicesBackupItem -Item $itemObj -ExpiryDateTimeUTC $expiryDate
    
    Write-Output ":: Job de Backup iniciado. ID: $($backupJob.Id)"
    
    # Opcional: Esperar confirmación (útil para CI/CD pipelines que deben bloquearse hasta que el backup termine)
    # En producción a veces se prefiere 'Fire and forget' para no bloquear el runbook mucho tiempo.
    # Aquí solo verificamos que se lanzó correctamente.
    
    if ($backupJob.Status -match "InProgress|Completed") {
        Write-Output ":: ✅ Solicitud de backup enviada correctamente."
    }

}
catch {
    Write-Error ":: CRITICAL FAILURE en Backup-on-Demand: $_"
    throw $_
}