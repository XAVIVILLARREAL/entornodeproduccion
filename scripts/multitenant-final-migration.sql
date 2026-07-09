-- ============================================================
-- Multi-tenant RLS — Migración final (todas las tablas)
-- ============================================================
-- Ejecutado: 2026-06-24
-- Resultado: 82/82 tablas con tenant_id, 80/82 con RLS
-- (xc_knex_migrationsv0 y xc_knex_migrationsv0_lock son sistema)
-- ============================================================

DO $$
DECLARE
    t text;
    tablas text[] := ARRAY[
        'agent_alert_config','agent_alerts_history','agent_deployments','agent_designs','agent_events',
        'agent_feedback','agent_memory','agent_system_docs','agent_templates',
        'audit_logs','catalogo_maestro','catalogo_modelos',
        'checkpoint_blobs','checkpoint_writes','checkpoints',
        'conversation_context','erp_apps','erp_users',
        'experiments','lifeos_notes','lifeos_tasks','lifeos_workspaces',
        'notification','test_mcp','test_migration',
        'xc_knex_migrationsv0','xc_knex_migrationsv0_lock'
    ];
BEGIN
    FOREACH t IN ARRAY tablas LOOP
        -- 1. Agregar columna tenant_id (default '1' = Tecshop/Xtreme)
        EXECUTE format('ALTER TABLE %I ADD COLUMN IF NOT EXISTS tenant_id TEXT NOT NULL DEFAULT ''1''', t);
        
        -- 2. Habilitar RLS
        EXECUTE format('ALTER TABLE %I ENABLE ROW LEVEL SECURITY', t);
        
        -- 3. Limpiar políticas viejas
        EXECUTE format('DROP POLICY IF EXISTS tenant_isolation_policy ON %I', t);
        
        -- 4. Crear política RLS multi-tenant
        EXECUTE format('CREATE POLICY tenant_isolation_policy ON %I FOR ALL TO anon USING (tenant_id = COALESCE(current_setting(''app.tenant_id'', true), ''1'')) WITH CHECK (tenant_id = COALESCE(current_setting(''app.tenant_id'', true), ''1''))', t);
        
        RAISE NOTICE '[OK] % — tenant_id + RLS', t;
    END LOOP;
END $$;

-- Recargar schema cache de PostgREST
NOTIFY pgrst;
