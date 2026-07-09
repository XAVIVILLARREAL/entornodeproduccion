import psycopg2

conn = psycopg2.connect(
    host="localhost",
    port=9954,
    database="postgres",
    user="postgres",
    password="postgres"
)

cur = conn.cursor()

# Ver foto_recibo con contexto
print("=== FOTO_RECIBO - DISTRIBUCION ===")
cur.execute("""
    SELECT foto_recibo, COUNT(*) as total 
    FROM public.compras_ebay 
    GROUP BY foto_recibo 
    ORDER BY total DESC;
""")
for row in cur.fetchall():
    val = row[0] if row[0] else "(NULL/VACIO)"
    print(f"'{val}': {row[1]} registros")

# Ver algunos ejemplos de foto_recibo
print("\n=== EJEMPLOS DE foto_recibo ===")
cur.execute("""
    SELECT orden_id, foto_recibo, LENGTH(foto_recibo) as len
    FROM public.compras_ebay 
    WHERE foto_recibo IS NOT NULL
    LIMIT 5;
""")
for row in cur.fetchall():
    print(f"Orden: {row[0]}, Valor: '{row[1]}', Longitud: {row[2]}")

cur.close()
conn.close()