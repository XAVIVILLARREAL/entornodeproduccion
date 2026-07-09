-- Verificar tablas relacionadas con ebay
SELECT table_name FROM information_schema.tables WHERE table_schema = 'public' AND table_name LIKE '%ebay%';

-- Ver estructura de compras_ebay2 si existe
SELECT column_name, data_type FROM information_schema.columns WHERE table_name = 'compras_ebay2' ORDER BY ordinal_position;

-- Ver conteo de registros en compras_ebay
SELECT COUNT(*) as total FROM compras_ebay;