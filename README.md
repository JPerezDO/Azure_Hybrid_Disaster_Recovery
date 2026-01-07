# Arquitectura de Recuperación ante Desastres y Backup Híbrido en Azure

## 📌 Resumen del Proyecto

Diseño de una estrategia completa de continuidad de negocio (BCDR) para **EduX**, una plataforma educativa global con 18M de usuarios. El proyecto aborda la transición de una infraestructura on-premise a una arquitectura híbrida resiliente en Azure.

**Objetivos Clave:**

- Garantizar disponibilidad crítica para matrículas ($RTO \le 15$ min, $RPO \le 5$ min).
- Cumplimiento normativo (GDPR/FERPA) con retención de datos hasta 7 años.
- Optimización de costes mediante Tiering (Hot/Cool/Archive).

## 🏗️ Arquitectura Propuesta

![Diagrama de Arquitectura](assets/Azure-Hybrid-Recovery-Backup.png)

### Componentes Clave

- **Conectividad Híbrida:** ExpressRoute con VPN de respaldo conectando el Datacenter On-prem con Azure East US 2.
- **Replicación:** Uso de **Azure Site Recovery (ASR)** para la VM crítica de SQL Server.
- **Almacenamiento:** Azure Blob Storage con políticas de ciclo de vida (Lifecycle Management) para mover datos de _Hot_ a _Archive_.
- **Automatización:** Azure Automation y Event Grid para orquestar respuestas ante fallos de backup.

## 🛡️ Estrategia de Backup (Regla 3-2-1)

| Carga                  | Criticidad | RTO / RPO | Estrategia                                   |
| :--------------------- | :--------- | :-------- | :------------------------------------------- |
| **SQL Server (Core)**  | Alta       | 15m / 5m  | ASR (Failover) + Backup Diario (GRS)         |
| **Azure Blob (Vídeo)** | Media      | 4h / 1h   | Soft-delete + Versioning + Tiering a Archive |
| **Cosmos DB**          | Alta       | N/A       | Replicación Multirregión + Backup Continuo   |

> _Consulta el detalle completo de las políticas en [docs/backup-policy.md](docs/backup-policy.md)._

## 💰 Optimización de Costes

Se diseñó una matriz de almacenamiento para equilibrar redundancia y precio, estimando un ahorro significativo en retención a largo plazo (LTR).

- **Datos Críticos (SQL/Files):** Redundancia GRS para asegurar supervivencia ante desastres regionales.
- **Datos Masivos (Vídeo - 1.8 PB):** Uso agresivo de **Archive Tier** para datos históricos y ZRS para producción.

## 🧪 Plan de Pruebas y Validación (DR)

Se establecieron pruebas trimestrales de Failover para garantizar el cumplimiento de los SLAs.

- **Failover de SQL:** Test de ASR sin impacto en producción.
- **Restauración Granular:** Pruebas mensuales de recuperación de archivos en Azure Files.

---

_Este proyecto fue diseñado como parte de un desafío técnico avanzado de arquitectura Cloud._
