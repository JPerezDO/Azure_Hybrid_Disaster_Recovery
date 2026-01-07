<#
.SYNOPSIS
    Realiza una restauración Point-In-Time (PITR) de una base de datos SQL Server en Azure VM.
    
.DESCRIPTION
    Este Runbook automatiza el proceso de recuperación ante desastres para la base de datos crítica de Matrículas.
    Utiliza Azure Recovery Services Vault para restaurar la base de datos a un punto específico en el tiempo,
    creando una nueva base de datos en la misma instancia para evitar sobrescritura accidental de producción.
    
    Requisitos:
    - Módulos Az.Accounts, Az.RecoveryServices
    - Identidad Administrada (Managed Identity) con permisos de 'Backup Operator' en el Vault.

.PARAMETER VaultName
    Nombre del Recovery Services Vault.
.PARAMETER ResourceGroupName
    Grupo de recursos donde se encuentra el Vault.
.PARAMETER VMName
    Nombre de la VM que aloja el SQL Server.
.PARAMETER DatabaseName
    Nombre de la base de datos a restaurar (ej: "sqllb/Matriculas").
.PARAMETER TargetTime
    Fecha y hora UTC para el Point-In-Time Restore. Si se omite, usa T-15 minutos (último log).
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$VaultName = "RSV-EduX-Prod-EUS2",

    [Parameter(Mandatory=$true)]
    [string]$ResourceGroupName = "RG-EduX-Backup-EUS2",

    [Parameter(Mandatory=$true)]
    [string]$VMName = "VM-SQL-Matriculas-01",

    [Parameter(Mandatory=$true)]
    [string]$DatabaseName = "MatriculasDB",

    [Parameter(Mandatory=$false)]
    [DateTime]$TargetTime = (Get-Date).AddMinutes(-15).ToUniversalTime()
)

$ErrorActionPreference = "Stop"

try {
    
    # 1. Autenticación con Identidad Administrada (Seguridad)
    
    Write-Output ":: Conectando a Azure mediante Managed Identity..."
    Connect-AzAccount -Identity | Out-Null

    # 2. Obtener contexto del Almacén (Vault)
    
    Write-Output ":: Obteniendo Recovery Services Vault: $VaultName"
    $vault = Get-AzRecoveryServicesVault -Name $VaultName -ResourceGroupName $ResourceGroupName
    
    # Establecer el contexto del vault para la sesión actual
    Set-AzRecoveryServicesVaultContext -Vault $vault


    # 3. Localizar el Ítem de Backup (SQL Database)
    # Buscamos el contenedor (la VM) primero
    
    $container = Get-AzRecoveryServicesBackupContainer -ContainerType AzureVMAppContainer -FriendlyName $VMName
    
    if (-not $container) {
        throw "No se encontró el contenedor de backup para la VM: $VMName"
    }

    # Buscamos el ítem protegido (la base de datos)

    $item = Get-AzRecoveryServicesBackupItem -Container $container -WorkloadType MSSQL -Name $DatabaseName

    if (-not $item) {
        throw "No se encontró la base de datos protegida: $DatabaseName en $VMName"
    }

    Write-Output ":: Ítem encontrado: $($item.Name). Iniciando configuración de Restore."

    # 4. Configurar la Restauración (PITR)
    # Definimos el nombre de la DB restaurada para no pisar producción
    
    $restoredDbName = "${DatabaseName}_Restored_$(Get-Date -Format 'yyyyMMddHHmm')"
    
    Write-Output ":: Configurando Point-In-Time Restore para: $TargetTime (UTC)"
    Write-Output ":: Nombre de la base de datos destino: $restoredDbName"

    # Obtenemos la configuración de recuperación para restauración de carga de trabajo SQL
    $restoreConfig = Get-AzRecoveryServicesBackupWorkloadRecoveryConfig `
        -RecoveryPoint $item.LastRecoveryPoint `
        -TargetItem $item `
        -RestoreAsV2 `
        -PointInTime $TargetTime `
        -TargetContainer $container 
    
    # Ajustamos para que restaure como una nueva DB (OriginalWorkloadRestore = False implícito al cambiar nombre)
    $restoreConfig.RestoredDBName = $restoredDbName
    $restoreConfig.OverwriteWLIfpresent = "No"

    # 5. Ejecutar y Monitorear el Job

    Write-Output ":: Disparando Job de Restauración..."
    
    $restoreJob = Restore-AzRecoveryServicesBackupItem -WLRecoveryConfig $restoreConfig
    
    Write-Output ":: Job iniciado. ID: $($restoreJob.Id)"
    Write-Output ":: Esperando completado..."

    while ($restoreJob.Status -eq "InProgress") {
        Start-Sleep -Seconds 30
        $restoreJob = Get-AzRecoveryServicesBackupJob -Job $restoreJob
        Write-Output ":: Estado: $($restoreJob.Status) - Progreso: $($restoreJob.Duration)"
    }

    if ($restoreJob.Status -eq "Completed") {
        Write-Output ":: ✅ RESTORE EXITOSO. Base de datos disponible como: $restoredDbName"
    } else {
        throw ":: ❌ El Job de restauración falló con estado: $($restoreJob.Status). Detalles: $($restoreJob.ErrorDetails)"
    }

}
catch {
    Write-Error ":: CRITICAL FAILURE en Runbook Restore-DB-PITR: $_"
    throw $_
}