# Infraestructura actual y plan de Fase 1

Relevamiento de solo lectura del servidor de producción: **2026-12-02**.

## 1. Decisión

No se crea un servidor nuevo. Se reutiliza el servidor donde hoy corre `chatarroyo` y el deploy existente del repo `arroyo-back`.

El servidor también aloja arroyo-back, arroyo-front, n8n y nginx. La Fase 1 debe ordenar backups, storage, deploy, staging y monitoreo antes de sumar clientes.

## 2. Servidor

| Dato | Valor |
|---|---|
| Hostname | `arroyofitness` |
| IP | `187.127.21.178` |
| SO | Ubuntu 24.04.4 LTS, kernel 6.8.0-147 |
| CPU | 2 vCPU |
| RAM | 7.8 GiB totales; ~3.2 GiB usados; ~4.5 GiB disponibles |
| Swap | 2 GiB; ~355 MiB usados |
| Disco | 96 GB; 54 GB usados; 43 GB libres (56%) |
| Inodos | 6% usados |
| Docker | 29.4.0 |
| Docker Compose | v5.1.2 |
| Firewall | UFW inactivo |

## 3. Contenedores

| Contenedor | Imagen | Estado | Puerto |
|---|---|---|---|
| `chatwoot-rails-1` | `ghcr.io/thorque-software/chatwoot:latest` | Up 2 semanas | `0.0.0.0:3000` |
| `chatwoot-sidekiq-1` | `ghcr.io/thorque-software/chatwoot:latest` | Up 2 semanas | interno |
| `chatwoot-postgres-1` | `pgvector/pgvector:0.8.3-pg16-bookworm` | Up 4 semanas | `127.0.0.1:5432` |
| `chatwoot-redis-1` | `redis:8.8-alpine` | Up 2 semanas | `127.0.0.1:6379` |
| `nginx` | `nginx:alpine` | Up 44 horas | `0.0.0.0:80` |
| `back` | `arroyo-back:fc1ed5e...` | Up 44 horas (healthy) | interno 3001 |
| `front` | `arroyo-front:latest` | Up 44 horas | interno 3000 |
| `db` | `postgres:17.7-alpine` | Up 2 semanas (healthy) | interno 5432 |
| `n8n` | `docker.n8n.io/n8nio/n8n` | Up 2 semanas | `0.0.0.0:5678` |

No hay 443 en el servidor: TLS termina en Cloudflare y el origen escucha HTTP en el puerto 80.

## 4. Volúmenes y datos

| Volumen | Tamaño | Uso |
|---|---:|---|
| `chatwoot_storage_data` | 31.28 GB | Adjuntos locales de Chatwoot |
| `arroyo-back_media` | 4.24 GB | Media de arroyo-back |
| `n8n_data` | 1.42 GB | n8n |
| `chatwoot_postgres_data` | 548 MB | Postgres de Chatwoot |
| `arroyo-back_pgdata` | 76 MB | Postgres de arroyo-back |
| `ecommerce_arroyo-v2_mysql` | 283 MB | Sin uso aparente |
| `chatwoot_redis_data` | 518 KB | Redis |

Adjuntos: **30 GB, 41.020 archivos**.

Base de Chatwoot:

| Dato | Valor |
|---|---|
| Base activa | `chatwoot_production` |
| Tamaño | 412 MB |
| Cuentas | 1 (`Arroyo Fitness`, locale 12, activa) |
| Usuarios | 5 |
| Conversaciones | 12.085 |
| Mensajes | 261.800 |
| Adjuntos | 41.021 blobs |
| Inboxes | 3: Web, WhatsApp, Arroyo Evolution |
| Etiquetas | 20 |

> La base `chatwoot` existe pero está vacía. La app usa `chatwoot_production`.

Tablas más grandes: `messages` (250 MB), `arroyo_opportunity_events` (26 MB), `reporting_events` (25 MB), `contact_inboxes` (17 MB), `contacts` (16 MB), `active_storage_blobs` (14 MB), `conversations` (11 MB).

Datos de Arroyo:

| Tabla | Filas |
|---|---:|
| `arroyo_opportunities` | 3.599 |
| `arroyo_opportunity_events` | 76.244 |
| `arroyo_follow_ups` | 402 |
| `arroyo_post_sale_purchases` | 134 |
| `arroyo_assignment_events` | 4.655 |

## 5. Aplicación

| Dato | Valor |
|---|---|
| Versión | 4.14.2 |
| Imagen | `ghcr.io/thorque-software/chatwoot:latest` |
| Commit embebido | `ed05e0899c368437d64a65662919a2d2fc879eb1` |
| Imagen creada | 2026-11-17 |
| Health | `/api` → `queue_services: ok`, `data_services: ok`; `/health` → `woot` |
| `FRONTEND_URL` | `https://chatarroyo.thorque.com.ar` |
| `ACTIVE_STORAGE_SERVICE` | `local` |
| `S3_BUCKET_NAME` | vacío |
| `AWS_*` | vacíos |
| `FORCE_SSL` | `false` |
| `ENABLE_PUSH_RELAY_SERVER` | `true` |
| `RAILS_ENV` en `.env` | `development` (el compose lo pisa a `production`) |
| `MAILER_SENDER_EMAIL` | `Chatwoot <accounts@chatwoot.com>` |
| `FB_*` / `IG_*` | vacíos |
| Redis | Sin password; bind a `127.0.0.1` |

## 6. Deploy actual

El deploy vive en `Thorque-Software/arroyo-back`, workflow `Production deploy` (`.github/workflows/prod.yml`), job `deploy-chatwoot`.

Hace lo siguiente:

1. Copia `infra/chatwoot/docker-compose.yaml` desde el repo `arroyo-back` a `/home/ubuntu/chatwoot/docker-compose.yaml`.
2. Usa el `.env` existente en `/home/ubuntu/chatwoot`.
3. Hace `pg_dump` de `chatwoot_production` a `/home/ubuntu/backup/chatwoot_predeploy_<fecha>.dump`.
4. Conserva los últimos 5 dumps.
5. `docker compose pull` y `docker compose up -d postgres redis`.
6. Corre `rails db:chatwoot_prepare`.
7. `docker compose up -d --remove-orphans` y reinicia rails/sidekiq si hubo migraciones.
8. `docker image prune -f`.

### Problemas detectados

- **Imagen mutable:** el compose usa `chatwoot:latest`. El job no fija `CHATWOOT_IMAGE` al SHA. El deploy puede traer un commit distinto al esperado.
- **Deploy acoplado:** el job `deploy-chatwoot` corre en cada push a `main` de `arroyo-back`, aunque no haya cambios en Chatwoot.
- **Rollback débil:** `docker image prune -f` puede borrar la imagen anterior; no hay tag inmutable para volver.
- **Healthcheck incompleto:** el job `healthcheck` depende de `deploy` (arroyo-back), no de `deploy-chatwoot`, y pega a `/api/v1/eso` en el host, no a Chatwoot.
- **Sin backup de adjuntos:** solo se respalda la base.
- **Backup en el mismo servidor:** los dumps están en `/home/ubuntu/backup`, no fuera del servidor.
- **Sin retención larga:** se conservan 5 dumps predeploy; no hay backup diario ni mensual.
- **`.env` con `RAILS_ENV=development`:** el compose lo pisa, pero es confuso y peligroso si alguien corre un comando fuera del contenedor.

## 7. Backups actuales

- `/home/ubuntu/backup/` tiene dumps manuales/predeploy desde octubre; el más nuevo es del 17/11/2026.
- `/home/ubuntu/backups/` tiene un dump del 16/11/2026.
- `crontab` de `ubuntu` y `root`: vacío.
- No hay systemd timer de backup.
- No hay copia fuera del servidor.
- `env.prod` está en el mismo servidor.

**Riesgo:** si se pierde el disco, se pierden base, adjuntos y backups.

## 8. Red y dominios

| Dominio | DNS | Origen |
|---|---|---|
| `chatarroyo.thorque.com.ar` | Cloudflare | nginx → `host.docker.internal:3000` |
| `chat.thorque.com.ar` | `2.25.198.60` (no es el servidor) | Sin configurar |
| `n8narroyo.thorque.com.ar` | Cloudflare | nginx → `host.docker.internal:5678` |
| `chatwoot.arroyo.thorque.com.ar` | Sin DNS | Bloque nginx → `host.docker.internal:8004` (sin servicio escuchando) |

- `chatarroyo` responde por Cloudflare con HTTP/2; el origen es HTTP.
- El bloque nginx de `chatarroyo` ya pasa WebSockets (`Upgrade`/`Connection`) y tiene `client_max_body_size 0`.
- El nginx se configura desde `arroyo-back/infra/nginx/nginx.conf`; no desde el repo de Chatwoot.
- Para `chat.thorque.com.ar` hay que crear el DNS en Cloudflare y agregar el `server_name` en nginx (o una regla de origen que reescriba el Host).

## 9. Capacidad

- 2 vCPU y 7.8 GiB con Rails (~885 MB), Sidekiq (~1 GB), n8n (~610 MB), nginx, back, front y dos Postgres.
- Load average ~0.5; hay margen hoy, pero el embudo de 30 días ya es pesado con un cliente.
- Disco: 54 GB usados, 43 GB libres. Los adjuntos son 30 GB y crecen.
- Build cache de Docker: ~4 GB recuperables.
- Para 4 clientes, la configuración actual es insuficiente. Planificar resize vertical (8 vCPU / 32 GB) o separar servicios antes del alta de clientes.

## 10. Plan de Fase 1

### Prioridad 1 — Backups

1. Backup diario de `chatwoot_production` a S3/R2 fuera del servidor.
2. Backup de adjuntos (cuando pasen a S3, versioning + lifecycle).
3. Retención: 30 diarios + 12 mensuales.
4. Restore probado en staging.
5. Documentar el runbook.

### Prioridad 2 — Deploy reproducible

1. Fijar `CHATWOOT_IMAGE` al SHA en `arroyo-back/infra/chatwoot/docker-compose.yaml` o en el job.
2. No deployar Chatwoot en cada push de `arroyo-back`; separar el trigger.
3. Mantener tags inmutables y no podar la imagen anterior.
4. Agregar healthcheck de Chatwoot (`/api` y `/health`) al job.
5. Mantener el backup predeploy, pero sumar el diario.

### Prioridad 3 — S3

1. Crear bucket privado y credenciales.
2. Configurar `ACTIVE_STORAGE_SERVICE`, `S3_BUCKET_NAME`, `AWS_*`.
3. Migrar 30 GB / 41.020 archivos con checksum.
4. Verificar subida/descarga/borrado.
5. Recién después borrar el volumen local.

### Prioridad 4 — Staging

1. Definir si va en el mismo servidor (compose separado, puertos, DB, Redis y prefijo S3) o en otra máquina.
2. No mandar mensajes reales ni leer IMAP real.
3. Usar un número de WhatsApp de prueba.
4. Probar restore y migraciones.

### Prioridad 5 — Monitoreo

1. Uptime de `chatarroyo` y `chat.thorque`.
2. Sentry para Rails/Sidekiq.
3. Disco, RAM, CPU, colas y jobs fallidos.
4. Alertas a Thorque.

### Prioridad 6 — Dominio

1. Crear DNS de `chat.thorque.com.ar` en Cloudflare.
2. Agregar `server_name chat.thorque.com.ar` en nginx.
3. Verificar TLS, WebSockets y adjuntos.
4. Mantener `chatarroyo` como alias.
5. Actualizar Meta, n8n y widget de forma coordinada.

## 11. Seguridad

- UFW está inactivo. Evaluar activarlo con reglas para 22, 80 y 443 (Cloudflare) sin romper Docker.
- Redis no tiene password, pero está bind a `127.0.0.1`.
- Hay secretos en texto plano en `.env`; es esperable, pero conviene limitar permisos y rotar los que hayan quedado expuestos.
- El origen HTTP detrás de Cloudflare puede estar usando “Flexible SSL”; evaluar “Full (strict)” con certificado de origen.
- No hay backups fuera del servidor: es el riesgo más grave.

## 12. Preguntas abiertas

- ¿Cloudflare lo administra Thorque? ¿Se puede crear el DNS de `chat.thorque.com.ar`?
- ¿Se puede hacer resize del servidor? ¿Ventana?
- ¿Qué proveedor de S3/R2?
- ¿Staging en el mismo servidor o en otra máquina?
- ¿Se puede modificar el repo `arroyo-back` para separar el deploy de Chatwoot?
- ¿Hay acceso al panel de Cloudflare para TLS y reglas?
