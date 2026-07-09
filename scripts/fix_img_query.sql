SELECT foto_recibo, COUNT(*) as total 
FROM public.compras_ebay 
GROUP BY foto_recibo 
ORDER BY total DESC;

SELECT orden_id, foto_recibo, LENGTH(foto_recibo) as len
FROM public.compras_ebay 
WHERE foto_recibo IS NOT NULL
LIMIT 5;