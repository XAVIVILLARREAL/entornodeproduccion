import psycopg2

conn = psycopg2.connect(
    host="localhost",
    port=9954,
    database="postgres",
    user="postgres",
    password="postgres"
)

cur = conn.cursor()
cur.execute("""
    SELECT column_name FROM information_schema.columns 
    WHERE table_name = 'compras_ebay'
    ORDER BY ordinal_position;
""")

print("=== COLUMNAS DE compras_ebay ===")
for row in cur.fetchall():
    print(row[0])

cur.close()
conn.close()