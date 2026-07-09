-- ============================================================
-- ACTUALIZACIÓN POLÍTICAS RLS — Usar app.tenant_id (vía pre_request)
-- PostgREST 14.13 con PGRST_DB_PRE_REQUEST=pre_request
-- ============================================================

DO $$
DECLARE
    tablas text[] := ARRAY[
        'cotizaciones','clientes','plantillas','catalogo_inventario',
        'asistencia','tickets_soporte','reparaciones','envios',
        'archivos','carpetas','user_settings','configuracion','configuracion_asistencia',
        'crm_actividad','crm_notas','crm_templates','crm_agentes',
        'crm_whatsapp_contactos','crm_whatsapp_conversaciones','crm_whatsapp_mensajes',
        'compras_ebay','compras_ebay2','compras_general','compras_global',
        'inventario_checklists','pedidos_globales','requisiciones',
        'catalogo_software_diesel','equipos_diagnostico_diesel',
        'gastos_fijos','gastos_variables','categorias_gastos',
        'cortes_caja','movimientos_caja','pagos_tdc','tarjetas_credito',
        'sueldos_cortes','sueldos_detalles','reportes_financieros','reportes_semanales',
        'metricas_diarias','tendencias_financieras','transiciones_estado',
        'okr_objetivos','okr_resultados_clave','tareas_kanban','auditoria_okrs',
        'logs_trazabilidad','logica_ebay_logs','estafeta_mirror',
        'seguimiento_ia','lead_followup','llamadas_transcritas',
        'agentes_comisiones','chat_interno'
    ];
    t text;
BEGIN
    FOREACH t IN ARRAY tablas LOOP
        IF EXISTS (SELECT 1 FROM pg_tables WHERE schemaname = 'public' AND tablename = t) THEN
            
            -- Eliminar política vieja
            EXECUTE format('DROP POLICY IF EXISTS tenant_isolation_policy ON %I', t);
            
            -- Crear nueva política usando app.tenant_id (seteado por pre_request)
            EXECUTE format(
                'CREATE POLICY tenant_isolation_policy ON %I 
                 FOR ALL TO web_anon 
                 USING (tenant_id = COALESCE(current_setting(''app.tenant_id'', true), ''1''))
                 WITH CHECK (tenant_id = COALESCE(current_setting(''app.tenant_id'', true), ''1''))',
                t
            );
            
            -- Habilitar RLS
            EXECUTE format('ALTER TABLE %I ENABLE ROW LEVEL SECURITY', t);
            
            RAISE NOTICE '[OK] %: política actualizada', t;
        END IF;
    END LOOP;
END $$;

-- Verificar
SELECT tablename, policyname FROM pg_policies 
WHERE schemaname = 'public' AND policyname = 'tenant_isolation_policy'
ORDER BY tablename;
