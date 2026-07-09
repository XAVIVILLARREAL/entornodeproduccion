#!/usr/bin/env python3
"""Debug script"""

with open('/app/ebay_stealth_scraper.py', 'r') as f:
    content = f.read()

# Buscar función
if 'def descargar_y_subir_imagen' in content:
    print("1. Función encontrada")
else:
    print("1. Función NO encontrada")

# Buscar firma con driver
if 'def descargar_y_subir_imagen(driver,' in content:
    print("2. Driver en firma encontrado")
else:
    print("2. Driver en firma NO encontrado")

# Buscar patrón try
if '    try:' in content:
    print("3. try: encontrado")
else:
    print("3. try: NO encontrado")

# Mostrar líneas alrededor de la función
lines = content.split('\n')
for i, line in enumerate(lines):
    if 'def descargar_y_subir_imagen' in line:
        print(f"4. Función en línea {i+1}")
        # Mostrar siguientes 10 líneas
        for j in range(i, min(i+15, len(lines))):
            print(f"   {j+1}: {lines[j][:80]}")
        break

# Contar líneas
print(f"5. Total líneas: {len(lines)}")