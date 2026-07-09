#!/usr/bin/env python3
"""Script simple para modificar el bot de eBay"""

# Leer el archivo
with open('/app/ebay_stealth_scraper.py', 'r', encoding='utf-8') as f:
    lines = f.readlines()

# Encontrar y modificar la línea de la función
new_lines = []
for line in lines:
    if 'def descargar_y_subir_imagen(img_url, orden_id, tipo="producto"):' in line:
        new_lines.append(line.replace('img_url, orden_id', 'driver, img_url, orden_id'))
    elif 'descargar_y_subir_imagen(' in line and 'driver,' not in line:
        # Modificar la llamada
        new_lines.append(line.replace('descargar_y_subir_imagen(', 'descargar_y_subir_imagen(driver, '))
    else:
        new_lines.append(line)

# Escribir el archivo modificado
with open('/app/ebay_stealth_scraper.py', 'w', encoding='utf-8') as f:
    f.writelines(new_lines)

print("✅ Función modificada exitosamente!")