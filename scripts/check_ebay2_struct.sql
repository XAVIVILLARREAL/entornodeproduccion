-- Ver estructura de compras_ebay2
SELECT column_name, data_type FROM information_schema.columns WHERE table_name = 'compras_ebay2' ORDER BY ordinal_position;

-- Ver conteo de compras_ebay2
SELECT COUNT(*) as total FROM compras_ebay2;

-- Ver últimas 5 compras en compras_ebay
SELECT orden_id, producto, fecha FROM compras_ebay ORDER BY created_at DESC LIMIT 5;