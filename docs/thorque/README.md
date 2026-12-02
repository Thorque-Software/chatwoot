# Portal Thorque — Plan de trabajo

Estado: **Fase 0 completada y servidor relevado** (2026-12-02). Próxima: **Fase 1 — backups, S3 y deploy reproducible**.

Este directorio reúne las decisiones y el inventario del fork Arroyo antes de convertirlo en el portal multi-cliente de Thorque.

## Alcance acordado

| Entra ahora | Queda para después |
|---|---|
| Fase 0: baseline, inventario y decisiones | Upgrade de Chatwoot (diferido) |
| Fase 1: infraestructura sobre el servidor actual, S3, staging, backups, monitoreo | Marca Thorque, español y PWA |
| Fase 2: migración de Arroyo a `chat.thorque.com.ar` | Reparto de conversaciones / reemplazo de n8n |
| Fase 3: configuración por módulos desde Super Admin y migración de la config de Arroyo | Bots + IA |
| Fase 3.5: rename interno `Arroyo::` → `Thorque::` | Instagram |
| | Uso y costos |

## Punto de partida

- Worktree: `/home/teti/Archivos/Thorque/chatwoot-portal`
- Rama de trabajo: `feat/thorque-fase-0`, desde `origin/arroyo/main`
- Baseline: commit `ed05e0899`
- Tag local: `arroyo-baseline-2026-12-02`
- Base upstream: `bec795f76` — Chatwoot `4.14.2` (10/06/2026)

> `origin/arroyo/dev` está 23 commits atrás de `origin/arroyo/main` y no tiene commits propios. Es ancestro de `main`; no se usa para este trabajo.

## Documentos

| Documento | Contenido |
|---|---|
| [ADR-001-alcance.md](ADR-001-alcance.md) | Decisiones de alcance, panel, módulos, migración, infra y upgrade |
| [INVENTARIO-FASE-0.md](INVENTARIO-FASE-0.md) | Inventario de código, configuración, valores hardcodeados, hooks y tests |
| [MIGRACION-CONFIG-ARROYO.md](MIGRACION-CONFIG-ARROYO.md) | Mapa del config actual al config por módulos y pasos de migración |
| [INFRA-ACTUAL-Y-FASE-1.md](INFRA-ACTUAL-Y-FASE-1.md) | Estado conocido del servidor y plan de infraestructura |

## Decisiones principales

1. **No hay panel Thorque nuevo.** Todo se maneja desde el Super Admin existente.
2. **Los módulos son de primera clase.** Registro en código + configuración JSONB por cuenta + pantalla en Super Admin.
3. **La configuración de Arroyo sale de la vista del cliente.** Las pantallas operativas siguen; la configuración no.
4. **El upgrade de Chatwoot queda diferido.** Se hace como proyecto aparte, después de validar los módulos.
5. **Se reutiliza el servidor y el deploy actuales.** No se crea un servidor nuevo ni un pipeline nuevo.
6. **Las etiquetas de Arroyo no se renombran todavía.** n8n sigue leyendo `noquierenada` y `venta-perdida`; los clientes nuevos arrancan con `no-interesado`.

## Hallazgos críticos del servidor (2026-12-02)

- Solo hay backups predeploy en `/home/ubuntu/backup`, en el mismo disco y sin cron. No hay copia fuera del servidor.
- 30 GB de adjuntos en storage local; S3 está vacío.
- El deploy de `arroyo-back` publica `chatwoot:latest` en cada push a `main`, sin tag inmutable ni healthcheck propio.
- `chat.thorque.com.ar` todavía no apunta al servidor; `chatarroyo.thorque.com.ar` sigue siendo el dominio activo.
- 2 vCPU / 7.8 GiB compartidos con arroyo-back, arroyo-front, n8n y nginx. Es poco para 4 clientes.
- El origen escucha HTTP en el puerto 80; TLS termina en Cloudflare. UFW está inactivo.

## Próximos pasos

1. Implementar backups diarios fuera del servidor y probar restore.
2. Implementar S3, monitoreo y staging.
3. Migrar Arroyo a `chat.thorque.com.ar` manteniendo `chatarroyo.thorque.com.ar` como alias.
4. Implementar el registro de módulos y la pantalla de Super Admin.
5. Migrar la configuración de Arroyo y validar comportamiento.
