SELECT column_name, data_type 
FROM information_schema.columns 
WHERE table_name = 'compras_ebay2' 
AND column_name IN ('productos_json','trackings_json','screenshot_detalle','detalle_json','foto_recibo')
ORDER BY column_name;