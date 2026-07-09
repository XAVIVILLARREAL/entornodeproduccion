import psycopg2

conn = psycopg2.connect(
    host="localhost",
    port=9954,
    database="postgres",
    user="postgres",
    password="postgres"
)

cur = conn.cursor()

# Buscar columnas relacionadas con imágenes
cur.execute("""
    SELECT column_name, data_type FROM information_schema.columns 
    WHERE table_name = 'compras_ebay'
    AND (column_name LIKE '%img%' OR column_name LIKE '%image%' 
         OR column_name LIKE '%foto%' OR column_name LIKE '%picture%'
         OR column_name LIKE '%url%')
    ORDER BY column_name;
""")

print("=== COLUMNAS DE IMÁGENES/URLS ===")
for row in cur.fetchall():
    print(f"{row[0]} ({row[1]})")

# Ver si hay valores no nulos
print("\n=== VALORES EN REGISTROS ===")
cur.execute("""
    SELECT orden_id, imagen_producto_url, imagen_producto_subida 
    FROM public.compras_ebay 
    WHERE imagen_producto_url IS NOT NULL 
    OR imagen_producto_subida IS NOT NULL
    LIMIT 10;
""")
for row in cur.fetchall():
    print(row)

cur.close()
conn.close()