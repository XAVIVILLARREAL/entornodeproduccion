# Entorno de Produccion ERP

Stack completo de produccion del ERP, Docker Compase + servicios auxiliares.

## Estructura

- docker-compose.yml       - Stack principal ERP
- docker-compose.ha.yml    - High-availability overrides
- Dockerfile               - ERP app
- Dockerfile.*             - Servicios auxiliares
- nginx.conf               - Nginx reverse proxy
- scripts/                 - Scripts de deploy/mantenimiento
- aux-stack/               - Stack auxiliar (kanban, reasonix, etc.)

## Servicios en Produccion

ERP App, PostgREST, PostgreSQL, MinIO, Chatwoot, Evolution API,
Nginx, Activepieces, Sales Agent, Cline Kanban, Reasonix,
Obsidian, OpenHands, Termix, Tailscale

## Server

Proxmox VE 9.2.2 - 31GB RAM - pve - 100.101.69.79
