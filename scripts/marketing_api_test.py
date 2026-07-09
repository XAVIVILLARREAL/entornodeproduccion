#!/usr/bin/env python3
"""Script para insertar datos de prueba en marketing_engine"""
import psycopg2

# Conexión
db = psycopg2.connect(
    host="marketing_db",
    port=5432,
    dbname="postgres",
    user="postgres",
    password="Produccion1520-"
)
c = db.cursor()

# Insertar prompts de prueba
prompts = [
    ("imagegen", "nexIQ", "tech", "Create a hero image for nexIQ brand showing precision technology", "CEO"),
    ("copygen", "nexIQ", "professional", "Write compelling copy for nexIQ products highlighting durability", "CEO"),
    ("imagegen", "caterpillar", "industrial", "Generate industrial-style imagery for Caterpillar brand", "CEO"),
]

for agent_type, brand, style, prompt_text, created_by in prompts:
    c.execute("""
        INSERT INTO marketing_engine.agent_prompts 
        (agent_type, brand, style, prompt_text, created_by)
        VALUES (%s, %s, %s, %s, %s)
        RETURNING id
    """, (agent_type, brand, style, prompt_text, created_by))
    result = c.fetchone()
    print(f"Insertado: {result[0]}")

db.commit()
print("Datos insertados exitosamente!")

# Verificar
c.execute("SELECT COUNT(*) FROM marketing_engine.agent_prompts")
print(f"Total de prompts: {c.fetchone()[0]}")

db.close()