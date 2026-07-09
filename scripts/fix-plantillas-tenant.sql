-- ============================================================
-- FIX: Plantillas tenant_id backfill + UPDATE trigger
-- Ejecutar en Supabase SQL Editor
-- ============================================================

-- 1. Backfill legacy templates (tenant_id = NULL)
UPDATE public.plantillas 
SET tenant_id = '1' 
WHERE tenant_id IS NULL;

-- 2. Add UPDATE trigger to keep tenant_id in sync
DROP TRIGGER IF EXISTS trg_tenant_id ON public.plantillas;

CREATE OR REPLACE FUNCTION trg_set_tenant_id()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.tenant_id IS NULL OR NEW.tenant_id = '1' THEN
    NEW.tenant_id := COALESCE(current_setting('app.tenant_id', true), '1');
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_tenant_id 
BEFORE INSERT OR UPDATE ON public.plantillas 
FOR EACH ROW EXECUTE FUNCTION trg_set_tenant_id();

-- 3. Verify
SELECT id, name, tenant_id, status 
FROM public.plantillas 
WHERE status = 'active'
ORDER BY tenant_id, name;

-- 4. Check trigger exists
SELECT trigger_name, event_manipulation, action_timing
FROM information_schema.triggers 
WHERE event_object_table = 'plantillas' AND trigger_name = 'trg_tenant_id';