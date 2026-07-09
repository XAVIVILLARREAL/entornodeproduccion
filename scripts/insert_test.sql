-- Insertar dato de prueba en compras_ebay
INSERT INTO compras_ebay (orden_id, producto, total_usd, estatus, fecha)
VALUES ('EBAY-DIRECT-001', 'HP ProBook Test Directo', 159.99, 'Pagado', NOW());

-- Verificar que se insertó
SELECT orden_id, producto, total_usd, estatus FROM compras_ebay WHERE orden_id = 'EBAY-DIRECT-001';