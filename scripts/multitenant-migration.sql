-- ============================================================
-- MIGRACIÓN MULTI-TENANT — ERP Nexus
-- Fecha: 2026-06-23
-- PostgREST: 14.13
-- Estrategia: Base de datos única con RLS (Row-Level Security)
-- 
-- Tenant 1: Tecshop / Xtreme Diagnostics (datos históricos)
-- Tenant 2: Quantum Solar
-- ============================================================

-- Tablas a migrar: todas las tablas de negocio del ERP
-- Se excluyen tablas de infraestructura (agent_*, checkpoint_*, 
-- lifeos_*, notification, experiments, test_*, xc_knex_*, etc.)
-- que no contienen datos multi-tenant o son gestionadas por sistemas internos.

DO $$
DECLARE
    tablas text[] := ARRAY[
        -- === CORE ERP ===
        'cotizaciones',
        'clientes',
        'plantillas',
        'catalogo_inventario',
        'asistencia',
        'tickets_soporte',
        'reparaciones',
        'envios',
        'archivos',
        'carpetas',
        'user_settings',
        'configuracion',
        'configuracion_asistencia',
        
        -- === CRM ===
        'crm_actividad',
        'crm_notas',
        'crm_templates',
        'crm_agentes',
        'crm_whatsapp_contactos',
        'crm_whatsapp_conversaciones',
        'crm_whatsapp_mensajes',
        
        -- === COMPRAS / INVENTARIO ===
        'compras_ebay',
        'compras_ebay2',
        'compras_general',
        'compras_global',
        'inventario_checklists',
        'pedidos_globales',
        'requisiciones',
        'catalogo_software_diesel',
        'equipos_diagnostico_diesel',
        
        -- === FINANZAS ===
        'gastos_fijos',
        'gastos_variables',
        'categorias_gastos',
        'cortes_caja',
        'movimientos_caja',
        'pagos_tdc',
        'tarjetas_credito',
        'sueldos_cortes',
        'sueldos_detalles',
        'reportes_financieros',
        'reportes_semanales',
        'metricas_diarias',
        'tendencias_financieras',
        'transiciones_estado',
        
        -- === OKRs / TAREAS ===
        'okr_objetivos',
        'okr_resultados_clave',
        'tareas_kanban',
        'auditoria_okrs',
        
        -- === LOGS / TRAZABILIDAD ===
        'logs_trazabilidad',
        'logica_ebay_logs',
        'estafeta_mirror',
        'seguimiento_ia',
        'lead_followup',
        'llamadas_transcritas',
        
        -- === AGENTES / COMISIONES ===
        'agentes_comisiones',
        
        -- === CHAT INTERNO ===
        'chat_interno'
    ];
    t text;
    col_exists boolean;
BEGIN
    FOREACH t IN ARRAY tablas LOOP
        -- Verificar si la tabla existe
        IF EXISTS (SELECT 1 FROM pg_tables WHERE schemaname = 'public' AND tablename = t) THEN
            
            -- 1. Añadir columna tenant_id (si no existe)
            SELECT EXISTS (
                SELECT 1 FROM information_schema.columns 
                WHERE table_schema = 'public' AND table_name = t AND column_name = 'tenant_id'
            ) INTO col_exists;
            
            IF NOT col_exists THEN
                EXECUTE format(
                    'ALTER TABLE %I ADD COLUMN IF NOT EXISTS tenant_id TEXT NOT NULL DEFAULT ''1''',
                    t
                );
                RAISE NOTICE '[OK] %: columna tenant_id añadida', t;
            ELSE
                RAISE NOTICE '[SKIP] %: tenant_id ya existe', t;
            END IF;
            
            -- 2. Habilitar RLS
            EXECUTE format('ALTER TABLE %I ENABLE ROW LEVEL SECURITY', t);
            
            -- 3. Eliminar política antigua si existe
            EXECUTE format('DROP POLICY IF EXISTS tenant_isolation_policy ON %I', t);
            
            -- 4. Crear política de aislamiento por tenant
            --    Lee el header x-tenant-id enviado por el BFF a través de PostgREST
            --    Si no hay header (fallback, desarrollo local, o superuser), default '1'
            EXECUTE format(
                'CREATE POLICY tenant_isolation_policy ON %I 
                 FOR ALL 
                 TO web_anon 
                 USING (tenant_id = COALESCE(current_setting(''request.header.x-tenant-id'', true), ''1''))
                 WITH CHECK (tenant_id = COALESCE(current_setting(''request.header.x-tenant-id'', true), ''1''))',
                t
            );
            
            RAISE NOTICE '[OK] %: RLS habilitado + política tenant_isolation_policy creada', t;
        ELSE
            RAISE NOTICE '[SKIP] %: tabla no existe en schema public', t;
        END IF;
    END LOOP;
END $$;

-- ============================================================
-- VERIFICACIÓN FINAL
-- ============================================================
SELECT 
    table_name, 
    column_name,
    (SELECT COUNT(*) FROM pg_policies WHERE tablename = t.table_name AND policyname = 'tenant_isolation_policy') as tiene_rls
FROM information_schema.columns t
WHERE table_schema = 'public' 
  AND column_name = 'tenant_id'
ORDER BY table_name;
