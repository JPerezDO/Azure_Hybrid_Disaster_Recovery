# Políticas de Backup y Retención de Datos

Este documento define la matriz de protección de datos para EduX, especificando frecuencias, periodos de retención y configuraciones de seguridad (inmutabilidad y cifrado) para cada carga de trabajo crítica.

## Matriz de Políticas de Backup

| Recurso / Carga                      | Criticidad     | Servicio & Frecuencia                                                          | Retención (D/W/M/Y)                                   | Vault & Redundancia                                                 | Seguridad & Compliance                                         | Notas Técnicas                                                      |
| :----------------------------------- | :------------- | :----------------------------------------------------------------------------- | :---------------------------------------------------- | :------------------------------------------------------------------ | :------------------------------------------------------------- | :------------------------------------------------------------------ |
| **SQL Server**<br>(Matrículas)       | **Alta**       | **Azure Backup (MABS/DPM + RSV)** + ASR<br>Freq: Full diaria + Log cada 15 min | **D:** 14 / **W:** 4<br>**M:** 12 / **Y:** 7          | **Recovery Services Vault**<br>Redundancia: **GRS**                 | **Inmutabilidad:** Sí (logs)<br>**Cifrado:** CMK (Key Vault)   | **RTO ≤ 15 min / RPO ≤ 5 min**<br>Failover híbrido con ASR.         |
| **Azure Blob**<br>(Vídeo/Assets)     | **Media/Alta** | **Nativo + Backup Vault**<br>Freq: Continua (Versioning/Soft-delete)           | **D:** 30 (Soft-delete)<br>**Y:** 7-10 (Archive Tier) | **Backup Vault**<br>Redundancia: **ZRS** (Prod) / **LRS** (Archive) | **Inmutabilidad:** Time-based (WORM)<br>**Cifrado:** SSE + CMK | Volumen ~1,8 PB.<br>Requiere Tiering agresivo (Hot/Cool/Archive).   |
| **Azure Files**<br>(Docs Académicos) | **Alta**       | **Snapshots + Azure Backup**<br>Freq: 2 veces/día                              | **D:** 7 / **W:** 4<br>**M:** 12 / **Y:** 7           | **Recovery Services Vault**<br>Redundancia: **GRS**                 | **Inmutabilidad:** Sí<br>**Cifrado:** Entra ID + KV            | ~18 TB.<br>Soporta restauración granular por archivo.               |
| **Cosmos DB**                        | **Alta**       | **Backups Nativos**<br>Freq: Automática                                        | **D:** 7 (Default)<br>**Y:** 7 (LTR Policy)           | **Interno (Azure)**<br>Redundancia: **Multirregión**                | **Inmutabilidad:** No<br>**Cifrado:** SSE + CMK                | Base de datos distribuida globalmente.<br>Restores "Point-in-time". |
| **App Service / KeyVault**           | **Media**      | **ARM Templates + Azure Backup**<br>Freq: Semanal                              | **M:** 6<br>**Y:** 7                                  | **Backup Vault**<br>Redundancia: **LRS**                            | **Inmutabilidad:** No<br>**Cifrado:** RBAC + KV                | Respaldo de configuraciones e identidades.                          |

> **Leyenda de Retención:** **D** (Días), **W** (Semanas), **M** (Meses), **Y** (Años).

## Exclusiones y Notas del Plan

- **Data Lake (ADLS Gen2):** No se incluye en este plan de backups clásico (Azure Backup). Su protección se realiza mediante redundancia (LRS/ZRS/GRS), snapshots y pipelines de reingesta, debido a su naturaleza analítica y gran volumen.
- **Recovery Services Vault (RSV):** Se utiliza para cargas que requieren orquestación profunda (SQL en VM, Azure Files).
- **Backup Vault:** Se utiliza para cargas nativas de Azure (Blobs, Discos gestionados).
