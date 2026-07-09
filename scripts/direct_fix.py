#!/usr/bin/env python3
"""Script para modificar el archivo directamente"""
import sys

# Leer el archivo
try:
    with open('/app/ebay_stealth_scraper.py', 'r', encoding='utf-8') as f:
        lines = f.readlines()
    
    modified = False
    new_lines = []
    
    for line in lines:
        # Buscar la línea específica
        if 'def descargar_y_subir_imagen(img_url, orden_id, tipo="producto"):' in line:
            # Reemplazar
            new_line = line.replace(
                'def descargar_y_subir_imagen(img_url, orden_id, tipo="producto"):',
                'def descargar_y_subir_imagen(driver, img_url, orden_id, tipo="producto"):'
            )
            new_lines.append(new_line)
            modified = True
            print(f"✅ Modificada línea: {line.strip()}")
            print(f"   -> {new_line.strip()}")
        elif 'descargar_y_subir_imagen(\n                            compra[\'imagen_producto_url\'],' in line or 'descargar_y_subir_imagen(compra[\'imagen_producto_url\'],' in line:
            # Reemplazar llamadas
            if 'driver,' not in line:
                new_line = line.replace(
                    'descargar_y_subir_imagen(',
                    'descargar_y_subir_imagen(driver, '
                )
                new_lines.append(new_line)
                modified = True
                print(f"✅ Modificada llamada: {line.strip()}")
            else:
                new_lines.append(line)
        else:
            new_lines.append(line)
    
    if modified:
        with open('/app/ebay_stealth_scraper.py', 'w', encoding='utf-8') as f:
            f.writelines(new_lines)
        print("\n✅ Archivo guardado exitosamente!")
    else:
        print("\n⚠️ No se encontró el patrón para modificar")
        
except Exception as e:
    print(f"❌ Error: {e}")
    sys.exit(1)