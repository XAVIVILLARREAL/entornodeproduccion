# Diagnóstico del scraper

## Problemas encontrados

1. **Paginación**: Selector `a:has-text('Next')` no coincide con eBay actual
2. **Producto**: `a[href*='/itm/']` no encuentra nombres de producto
3. **Bloqueos**: eBay bloquea detalles de orden ("no se encontró")
4. **Fotos**: Screenshot no se toma porque la orden está bloqueada
5. **Solo 25 items**: Sin paginación funcional

## Datos guardados en DB

Revisar qué datos necesita el frontend:
- `imagen_producto_url`: foto del producto
- `screenshot_detalles`: screenshot de la página de detalle (recibo)
- `foto_recibo`: foto del recibo procesada
- `producto`, `orden_id`, `fecha_compra`, `total_usd`, `estado`, `vendedor`
- `tracking`, `direccion_envio`, `metodo_pago`

## Próximos pasos

1. Analizar estructura actual de eBay via CDP
2. Actualizar selectores
3. Probar nuevamente
4. Iterar
