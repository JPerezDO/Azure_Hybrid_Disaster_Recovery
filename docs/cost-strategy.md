# Estrategia de Costos y Almacenamiento

Este documento detalla la estrategia de optimización de costes y elección de redundancia para la arquitectura de backup híbrida de EduX. Se prioriza el uso de _Tiering_ (niveles de acceso) para equilibrar el coste del almacenamiento masivo con los requisitos de recuperación (RTO) y retención a largo plazo (LTR).

## Matriz de Costos y Tiers

| Recurso / Carga                  | Backup Tier & Redundancia                                                                            | Volumen Estimado (Actual)         | Estimación 7 Años                 | Optimización Aplicada                                        |
| :------------------------------- | :--------------------------------------------------------------------------------------------------- | :-------------------------------- | :-------------------------------- | :----------------------------------------------------------- |
| **SQL Server**<br>(Matrículas)   | **Hot** (operativo) + **Archive** (LTR)<br>Redundancia: **GRS**                                      | 1,4 TB data<br>+ 0,7 TB logs      | ~70 TB acumulado<br>(Full + Logs) | Compresión SQL nativa                                        |
| **Azure Blob**<br>(Vídeo/Assets) | **Hot** (65%) / **Cool** (25%) / **Archive** (10%)<br>Redundancia: **ZRS** (prod), **LRS** (Archive) | ~1,8 PB inicial<br>+ 60-80 TB/mes | ~6-7 PB                           | Tiering automático (Lifecycle Mgmt), exclusión de duplicados |
| **Azure Files**<br>(Académicos)  | **Hot** (operativo) + **Archive** (LTR)<br>Redundancia: **GRS**                                      | 18 TB inicial<br>+ 1 TB/mes       | ~100 TB                           | Snapshots diferenciales, deduplicación                       |
| **Cosmos DB**                    | Automático (interno servicio)<br>Redundancia: **Multirregión**                                       | 4 TB                              | ~25 TB                            | Backups nativos, solo LTR para datos críticos                |
| **App Service / Key Vault**      | **Hot** (config) + **Archive** (LTR)<br>Redundancia: **LRS**                                         | Config ligera<br>(< 1 TB)         | ~3-5 TB                           | ARM Templates (Infraestructura como Código)                  |

## Notas de Estrategia

- **SQL Server:** Se mantienen los backups recientes en nivel **Hot** para restauraciones operativas rápidas, rotando a **Archive** exclusivamente para el cumplimiento de retención de 7 años.
- **Azure Blob:** Debido al volumen masivo (Petabytes), se utiliza una combinación de Hot/Cool/Archive. El nivel **Archive** se reserva solo para LTR (Long Term Retention) para minimizar costes.
- **Azure Files:** Se asegura el cumplimiento normativo de datos académicos mediante redundancia geográfica (**GRS**) y retención a largo plazo en Archive.
- **Cosmos DB:** Los backups están incluidos en el servicio gestionado, utilizando las capacidades de restauración nativas (Point-in-time).
- **App Service / Key Vault:** Al ser datos de configuración, se opta por redundancia local (**LRS**) y nivel Archive para fines de auditoría, apoyándose en plantillas ARM para la recuperación.
