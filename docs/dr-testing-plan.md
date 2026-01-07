# Plan de Pruebas de Recuperación ante Desastres (DR) y Restauración

Este documento define el calendario, alcance y KPIs para validar la estrategia de continuidad de negocio de EduX. Las pruebas cubren desde la conmutación por error (failover) de sistemas críticos hasta la recuperación granular de activos.

## Matriz de Pruebas y Validación

| Tipo de Prueba                       | Alcance                                            | Periodicidad   | Procedimiento Resumido                                                                        | Evidencia Requerida                                          | Resultado / KPIs Esperados                         |
| :----------------------------------- | :------------------------------------------------- | :------------- | :-------------------------------------------------------------------------------------------- | :----------------------------------------------------------- | :------------------------------------------------- |
| **Failover ASR**<br>(SQL Matrículas) | VM SQL on-prem → Azure (East US 2)                 | **Trimestral** | Ejecutar test failover planificado;<br>validar conexión App/FrontEnd;<br>medir RTO/RPO.       | Reporte ASR, logs replicación,<br>captura de acceso exitoso. | **RTO ≤ 15 min**<br>**RPO ≤ 5 min**<br>Éxito ≥ 95% |
| **Restore SQL**<br>(MABS → RSV)      | Restaurar DB de 1 TB desde Recovery Services Vault | **Trimestral** | Lanzar restore full;<br>validar integridad de datos;<br>medir tiempo de recuperación.         | Job log RSV, query de validación,<br>tiempo medido.          | **Restore < 2 h**<br>Éxito ≥ 95%                   |
| **Restore Blob**<br>(PITR)           | Recuperación granular de blobs eliminados          | **Mensual**    | Simular borrado;<br>usar PITR para recuperar a timestamp previo;<br>verificar consistencia.   | Storage logs,<br>evidencia de objeto recuperado.             | **Restore < 30 min**<br>Éxito 100%                 |
| **Restore Azure Files**              | Recuperar carpeta o archivo individual (~1 GB)     | **Mensual**    | Lanzar restore desde snapshots;<br>validar accesibilidad y permisos.                          | Job log RSV,<br>comparación hash de archivo.                 | **Restore < 1 h**<br>Éxito ≥ 95%                   |
| **Restore Cosmos DB**                | Restaurar colección a nuevo account/region         | **Anual**      | Usar backup nativo LTR;<br>validar consistencia en consultas;<br>medir latencia post-restore. | Cosmos restore log,<br>consultas de validación.              | **RTO ≤ 4 h**<br>Éxito ≥ 95%                       |
| **Restore App Service**<br>(Config)  | Restaurar config/slot desde backup o ARM           | **Semestral**  | Simular pérdida de configuración;<br>restaurar desde ARM template;<br>validar endpoints.      | Deployment log,<br>captura portal Azure.                     | **Restore < 1 h**<br>Éxito 100%                    |

## Notas Adicionales

- **KPIs:** El cumplimiento de RTO/RPO es crítico para la carga de Matrículas. Cualquier desviación >10% requiere un análisis de causa raíz (RCA).
- **Evidencias:** Todas las evidencias deben ser almacenadas en el repositorio de auditoría correspondiente para cumplimiento normativo.
