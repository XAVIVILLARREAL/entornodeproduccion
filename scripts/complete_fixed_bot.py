#!/usr/bin/env python3
"""Script para verificar y aplicar cambios al bot"""

import re

# Leer el archivo
with open('/app/ebay_stealth_scraper.py', 'r', encoding='utf-8') as f:
    content = f.read()

# Mostrar contexto de la función actual
lines = content.split('\n')
for i, line in enumerate(lines):
    if 'descargar_y_subir_imagen' in line:
        start = max(0, i-1)
        end = min(len(lines), i+3)
        print(f"Linea {i+1}: {lines[i]}")
        if 'def ' in lines[i]:
            print("  --> DEFINICION DE FUNCION")
        if '(' in lines[i] and 'descargar_y_subir_imagen(' in lines[i]:
            print("  --> LLAMADA A FUNCION")