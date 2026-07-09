#!/usr/bin/env python3
"""Script robusto para modificar el bot"""

import re

# Leer archivo
with open('/app/ebay_stealth_scraper.py', 'r', encoding='utf-8') as f:
    content = f.read()

# Modificar la firma de la función
# Buscar: def descargar_y_subir_imagen(img_url,
# Reemplazar con: def descargar_y_subir_imagen(driver, img_url,
content = re.sub(
    r'def descargar_y_subir_imagen\((img_url)',
    'def descargar_y_subir_imagen(driver, \\1',
    content
)

# Modificar las llamadas a la función
# Buscar: descargar_y_subir_imagen(
# Reemplazar con: descargar_y_subir_imagen(driver,
# PERO solo si NO tiene driver ya
content = re.sub(
    r'(?<!driver,\s)descargar_y_subir_imagen\(',
    'descargar_y_subir_imagen(driver, ',
    content
)

# Guardar
with open('/app/ebay_stealth_scraper.py', 'w', encoding='utf-8') as f:
    f.write(content)

print("✅ Bot modificado!")
print("Verificando...")

# Verificar
with open('/app/ebay_stealth_scraper.py', 'r', encoding='utf-8') as f:
    new_content = f.read()
    
if 'def descargar_y_subir_imagen(driver,' in new_content:
    print("✅ Función actualizada con driver")
else:
    print("❌ No se encontró el patrón")

if 'descargar_y_subir_imagen(driver,' in new_content:
    print("✅ Llamadas actualizadas")
else:
    print("❌ No se actualizaron las llamadas")