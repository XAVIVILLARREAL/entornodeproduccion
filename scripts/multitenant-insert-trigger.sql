-- ============================================================
-- Multi-tenant INSERT trigger — auto-set tenant_id
-- ============================================================
-- Problema: al crear registros, el frontend no envía tenant_id.
-- PostgreSQL usaba DEFAULT '1', pero Tenant 2 necesita '2'.
-- RLS WITH CHECK rechazaba: '1' != '2'.
--
-- Solución: trigger BEFORE INSERT que lee app.tenant_id
-- (seteado por pre_request() en PostgREST desde X-Tenant-ID header)
-- ============================================================

CREATE OR REPLACE FUNCTION trg_set_tenant_id()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.tenant_id IS NULL OR NEW.tenant_id = '1' THEN
    NEW.tenant_id := COALESCE(current_setting('app.tenant_id', true), '1');
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- ============================================================
-- Aplicar a todas las tablas con tenant_id
-- ============================================================
DO $$
DECLARE
  r record;
BEGIN
  FOR r IN 
    SELECT DISTINCT c.table_name 
    FROM information_schema.columns c
    JOIN pg_tables t ON c.table_name = t.tablename AND t.schemaname = 'public'
    WHERE c.column_name = 'tenant_id' 
      AND c.table_schema = 'public'
  LOOP
    EXECUTE format('DROP TRIGGER IF EXISTS trg_tenant_id ON %I', r.table_name);
    EXECUTE format('CREATE TRIGGER trg_tenant_id BEFORE INSERT ON %I FOR EACH ROW EXECUTE FUNCTION trg_set_tenant_id()', r.table_name);
    RAISE NOTICE '[OK] Trigger tenant_id en %', r.table_name;
  END LOOP;
END $$;

NOTIFY pgrst;
