-- Agregar columnas faltantes a compras_ebay para el scraper
ALTER TABLE compras_ebay ADD COLUMN IF NOT EXISTS productos_json TEXT;
ALTER TABLE compras_ebay ADD COLUMN IF NOT EXISTS trackings_json TEXT;
ALTER TABLE compras_ebay ADD COLUMN IF NOT EXISTS detalle_json TEXT;
ALTER TABLE compras_ebay ADD COLUMN IF NOT EXISTS screenshot_detalle TEXT;
ALTER TABLE compras_ebay ADD COLUMN IF NOT EXISTS foto_recibo TEXT;

-- Ver estructura de la tabla
SELECT column_name, data_type FROM information_schema.columns WHERE table_name = 'compras_ebay' ORDER BY ordinal_position;