-- Función pre-request para PostgREST 14.13
-- Expone el header x-tenant-id como app.tenant_id para RLS
CREATE OR REPLACE FUNCTION pre_request() RETURNS void AS $$
DECLARE
  headers jsonb;
  tid text;
BEGIN
  headers := current_setting('request.headers', true)::jsonb;
  tid := headers->>'x-tenant-id';
  IF tid IS NULL OR tid = '' THEN
    tid := '1';
  END IF;
  PERFORM set_config('app.tenant_id', tid, true);
END;
$$ LANGUAGE plpgsql STABLE;
