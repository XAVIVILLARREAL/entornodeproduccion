-- ============================================
-- CREACIÓN DE TABLAS PARA PAGOS TDC - 19 Mayo 2026
-- ============================================

-- Table: tarjetas_credito
CREATE TABLE IF NOT EXISTS tarjetas_credito (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  nombre TEXT NOT NULL,
  banco TEXT NOT NULL,
  ultimos_digitos TEXT NOT NULL,
  fecha_corte INTEGER NOT NULL,
  fecha_limite_pago INTEGER NOT NULL,
  saldo_actual NUMERIC DEFAULT 0,
  linea_credito NUMERIC DEFAULT 0,
  color TEXT,
  status TEXT DEFAULT 'active',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Table: pagos_tdc
CREATE TABLE IF NOT EXISTS pagos_tdc (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tarjeta_id UUID REFERENCES tarjetas_credito(id) ON DELETE CASCADE,
  mes TEXT NOT NULL, -- Format: YYYY-MM
  monto_gastado NUMERIC DEFAULT 0,
  monto_pagado NUMERIC DEFAULT 0,
  fecha_pago TIMESTAMP WITH TIME ZONE,
  fecha_limite TIMESTAMP WITH TIME ZONE,
  status TEXT DEFAULT 'pendiente',
  notas TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index for performance
CREATE INDEX IF NOT EXISTS idx_pagos_tdc_tarjeta_id ON pagos_tdc(tarjeta_id);
CREATE INDEX IF NOT EXISTS idx_pagos_tdc_mes ON pagos_tdc(mes);

-- Grant permissions (if needed in this environment)
-- NOTE: Policies might need to be enabled manually if RLS is desired
ALTER TABLE tarjetas_credito ENABLE ROW LEVEL SECURITY;
ALTER TABLE pagos_tdc ENABLE ROW LEVEL SECURITY;

-- Simple "allow all" policies for now (match project style)
DROP POLICY IF EXISTS access_all ON tarjetas_credito;
CREATE POLICY access_all ON tarjetas_credito FOR ALL USING (true);
DROP POLICY IF EXISTS access_all ON pagos_tdc;
CREATE POLICY access_all ON pagos_tdc FOR ALL USING (true);

-- Agregar app a erp_apps
INSERT INTO erp_apps (name, is_native, permitted_users, created_at)
SELECT 'Pagos TDC', true, ARRAY['CEO','tecshopmty@gmail.com','laura','laura.villarreal']::text[], NOW()
WHERE NOT EXISTS (SELECT 1 FROM erp_apps WHERE lower(name) IN ('pagos tdc', 'tarjetas de credito', 'pagos_tdc'));

-- Recargar schema PostgREST
NOTIFY pgrst, 'reload schema';

SELECT 'Tablas TDC creadas exitosamente' as status;
