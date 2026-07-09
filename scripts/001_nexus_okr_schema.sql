-- 001_nexus_okr_schema.sql
-- Creación del esquema para el sistema de Planeación y OKRs (Nexus Workspace)

-- 1. Tabla: okr_objetivos
CREATE TABLE IF NOT EXISTS okr_objetivos (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    titulo TEXT NOT NULL,
    descripcion TEXT,
    periodo TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('draft', 'active', 'closed')),
    progreso_auto NUMERIC DEFAULT 0,
    owner_id TEXT NOT NULL, -- referenciando a erp_users.username
    color_theme TEXT DEFAULT 'blue',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 2. Tabla: okr_resultados_clave
CREATE TABLE IF NOT EXISTS okr_resultados_clave (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    objetivo_id UUID NOT NULL REFERENCES okr_objetivos(id) ON DELETE CASCADE,
    descripcion TEXT NOT NULL,
    metrica TEXT NOT NULL CHECK (metrica IN ('dinero', 'cantidad', 'porcentaje')),
    valor_meta NUMERIC NOT NULL,
    valor_actual NUMERIC DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 3. Tabla: tareas_kanban
CREATE TABLE IF NOT EXISTS tareas_kanban (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    resultado_clave_id UUID REFERENCES okr_resultados_clave(id) ON DELETE SET NULL,
    asignado_a TEXT NOT NULL, -- referenciando a erp_users.username
    titulo TEXT NOT NULL,
    descripcion TEXT,
    status TEXT NOT NULL DEFAULT 'todo' CHECK (status IN ('backlog', 'todo', 'in_progress', 'blocked', 'done')),
    prioridad TEXT NOT NULL DEFAULT 'med' CHECK (prioridad IN ('low', 'med', 'high', 'critical')),
    deadline TIMESTAMP WITH TIME ZONE,
    order_index NUMERIC DEFAULT 0,
    bloque_semanal TEXT, -- Identificador de sprint, ej '2026-W21'
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 4. Tabla: reportes_semanales
CREATE TABLE IF NOT EXISTS reportes_semanales (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    empleado_id TEXT NOT NULL,
    semana_inicio DATE NOT NULL,
    logros TEXT,
    bloqueos TEXT,
    score_animo INTEGER CHECK (score_animo >= 1 AND score_animo <= 5),
    feedback_ceo TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 5. Tabla: auditoria_okrs
CREATE TABLE IF NOT EXISTS auditoria_okrs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tabla_afectada TEXT NOT NULL,
    registro_id UUID NOT NULL,
    accion TEXT NOT NULL,
    detalles JSONB,
    usuario TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================
-- SEGURIDAD (RLS - Row Level Security)
-- ============================================

-- Habilitar RLS en todas las tablas
ALTER TABLE okr_objetivos ENABLE ROW LEVEL SECURITY;
ALTER TABLE okr_resultados_clave ENABLE ROW LEVEL SECURITY;
ALTER TABLE tareas_kanban ENABLE ROW LEVEL SECURITY;
ALTER TABLE reportes_semanales ENABLE ROW LEVEL SECURITY;
ALTER TABLE auditoria_okrs ENABLE ROW LEVEL SECURITY;

-- Políticas temporales súper permisivas para que la API funcione sin bloqueos (como en el resto del ERP)
-- El ERP delega el RBAC a nivel aplicación (por el token anon o JWT personalizado en headers o local storage).
-- Nota: La base de datos actual opera asumiendo accesos anon con control en UI, ajustaremos para public.

CREATE POLICY "acceso_publico_objetivos" ON okr_objetivos FOR ALL USING (true);
CREATE POLICY "acceso_publico_resultados" ON okr_resultados_clave FOR ALL USING (true);
CREATE POLICY "acceso_publico_tareas" ON tareas_kanban FOR ALL USING (true);
CREATE POLICY "acceso_publico_reportes" ON reportes_semanales FOR ALL USING (true);
CREATE POLICY "acceso_publico_auditoria" ON auditoria_okrs FOR ALL USING (true);

-- ============================================
-- TRIGGERS & FUNCIONES
-- ============================================

-- Trigger para actualizar `updated_at`
CREATE OR REPLACE FUNCTION update_modified_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS update_okr_objetivos_modtime ON okr_objetivos;
CREATE TRIGGER update_okr_objetivos_modtime BEFORE UPDATE ON okr_objetivos FOR EACH ROW EXECUTE FUNCTION update_modified_column();

DROP TRIGGER IF EXISTS update_tareas_kanban_modtime ON tareas_kanban;
CREATE TRIGGER update_tareas_kanban_modtime BEFORE UPDATE ON tareas_kanban FOR EACH ROW EXECUTE FUNCTION update_modified_column();

-- Función RPC para recalcular progreso de OKR basado en Key Results (y opcionalmente tareas si se requiere luego)
CREATE OR REPLACE FUNCTION recalcular_progreso_okr(p_objetivo_id UUID)
RETURNS void AS $$
DECLARE
    total_krs INTEGER;
    progreso_promedio NUMERIC;
BEGIN
    -- Calcula el % de avance de cada KR ((valor_actual / valor_meta) * 100) y saca el promedio
    SELECT COUNT(*), 
           COALESCE(AVG(
             CASE 
               WHEN valor_meta > 0 THEN LEAST((valor_actual / valor_meta) * 100, 100)
               ELSE 0 
             END
           ), 0)
    INTO total_krs, progreso_promedio
    FROM okr_resultados_clave
    WHERE objetivo_id = p_objetivo_id;

    IF total_krs > 0 THEN
        UPDATE okr_objetivos
        SET progreso_auto = ROUND(progreso_promedio, 2)
        WHERE id = p_objetivo_id;
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Exponer las tablas en el schema public de Supabase (PostgREST)
GRANT ALL ON okr_objetivos TO anon, authenticated;
GRANT ALL ON okr_resultados_clave TO anon, authenticated;
GRANT ALL ON tareas_kanban TO anon, authenticated;
GRANT ALL ON reportes_semanales TO anon, authenticated;
GRANT ALL ON auditoria_okrs TO anon, authenticated;

-- Forzar recarga del schema cache de PostgREST
NOTIFY pgrst, 'reload schema';
