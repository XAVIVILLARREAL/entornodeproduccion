-- ════════════════════════════════════════════════════════════════════════════
-- Activepieces — Schema initialization script
-- ════════════════════════════════════════════════════════════════════════════
-- EJECUTAR UNA SOLA VEZ en el servidor, después del primer deploy de Fase 1:
--
--   docker exec -i postgres-db psql -U postgres -d postgres < scripts/activepieces-init-schema.sql
--
-- Esto crea el schema 'activepieces' donde Activepieces guardará sus tablas.
-- Reusa el postgres-db existente (no requiere DB nueva).
--
-- Activepieces crea sus tablas automáticamente al arrancar (TypeORM migrations),
-- por lo que este script SOLO necesita crear el schema + permisos.
--
-- Idempotente: puede ejecutarse múltiples veces sin error.
-- ════════════════════════════════════════════════════════════════════════════

CREATE SCHEMA IF NOT EXISTS activepieces AUTHORIZATION postgres;

-- Permisos para el usuario de la app (default: postgres, configurable vía AP_POSTGRES_USERNAME)
GRANT ALL PRIVILEGES ON SCHEMA activepieces TO postgres;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA activepieces TO postgres;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA activepieces TO postgres;

-- Default privileges para tablas/sequences futuras (Activepieces crea tablas via migrations)
ALTER DEFAULT PRIVILEGES IN SCHEMA activepieces GRANT ALL ON TABLES TO postgres;
ALTER DEFAULT PRIVILEGES IN SCHEMA activepieces GRANT ALL ON SEQUENCES TO postgres;

-- Verificación
\dn activepieces

-- Después del primer arranque de Activepieces, verificar tablas:
-- SELECT table_schema, table_name FROM information_schema.tables
-- WHERE table_schema = 'activepieces' ORDER BY table_name;