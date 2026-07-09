-- ============================================================================
-- POLÍTICAS RLS PARA TABLA COTIZACIONES
-- ============================================================================

-- Paso 1: Eliminar políticas existentes (si hay)
DROP POLICY IF EXISTS cotizaciones_all_select ON cotizaciones;
DROP POLICY IF EXISTS cotizaciones_all_insert ON cotizaciones;
DROP POLICY IF EXISTS cotizaciones_all_update ON cotizaciones;
DROP POLICY IF EXISTS cotizaciones_all_delete ON cotizaciones;

-- Paso 2: Crear políticas públicas para web_anon
-- SELECT público
CREATE POLICY cotizaciones_all_select ON cotizaciones
FOR SELECT TO web_anon USING (true);

-- INSERT público
CREATE POLICY cotizaciones_all_insert ON cotizaciones
FOR INSERT TO web_anon WITH CHECK (true);

-- UPDATE público
CREATE POLICY cotizaciones_all_update ON cotizaciones
FOR UPDATE TO web_anon USING (true) WITH CHECK (true);

-- DELETE público (SIN WITH CHECK en DELETE)
CREATE POLICY cotizaciones_all_delete ON cotizaciones
FOR DELETE TO web_anon USING (true);

-- Paso 3: Otorgar permisos completos
GRANT SELECT, INSERT, UPDATE, DELETE ON cotizaciones TO web_anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON cotizaciones TO anon;

-- Paso 4: Recargar schema cache de PostgREST
NOTIFY pgrst, 'reload schema';