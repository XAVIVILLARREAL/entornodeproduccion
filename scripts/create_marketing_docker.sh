#!/bin/bash
# Script para crear el docker-compose del marketing-engine
# Ejecutar en el servidor

# Crear docker-compose.yml
cat > /tmp/docker-compose.yml << 'EOF'
version: '3.8'

services:
  marketing-api:
    image: python:3.11-slim
    container_name: marketing-api
    working_dir: /app
    volumes:
      - ./app:/app
    ports:
      - "8080:8080"
    environment:
      - DATABASE_URL=postgresql://postgres:postgres123@marketing_db:5432/postgres
      - GOOGLE_API_KEY=AIzaSyBWwZlBn6MU-RXzIDGGU4ZyYEgkT_fDpVM
    command: bash -c "pip install -r requirements.txt && uvicorn main:app --host 0.0.0.0 --port 8080"
    depends_on:
      - marketing_db
    restart: unless-stopped

networks:
  default:
    external:
      name: xtreme-network
EOF

# Crear requirements.txt
cat > /tmp/requirements.txt << 'EOF'
fastapi==0.109.0
uvicorn==0.27.0
psycopg2-binary==2.9.9
google-generativeai==0.8.5
pydantic==2.5.3
python-dotenv==1.0.0
EOF

# Crear main.py (API principal)
cat > /tmp/main.py << 'EOF'
"""
Marketing Engine API - FastAPI
Conecta el ERP con los agentes de generación de contenido
"""
import os
import psycopg2
from psycopg2.extras import RealDictCursor
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from typing import Optional, List
from datetime import datetime
import google.generativeai as genai

# Configuración
DATABASE_URL = os.getenv("DATABASE_URL", "postgresql://postgres:postgres123@marketing_db:5432/postgres")
GOOGLE_API_KEY = os.getenv("GOOGLE_API_KEY", "AIzaSyBWwZlBn6MU-RXzIDGGU4ZyYEgkT_fDpVM")

# Inicializar Google AI
genai.configure(api_key=GOOGLE_API_KEY)

# FastAPI app
app = FastAPI(title="Marketing Engine API", version="1.0.0")

# CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Modelos Pydantic
class CommandRequest(BaseModel):
    command: str
    target_agent: Optional[str] = None
    parameters: Optional[dict] = None
    created_by: str = "CEO"

class PromptCreate(BaseModel):
    agent_type: str
    brand: Optional[str] = None
    style: Optional[str] = None
    prompt_text: str
    created_by: str = "CEO"

class ReferenceCreate(BaseModel):
    agent_type: str
    brand: Optional[str] = None
    style: Optional[str] = None
    storage_url: str
    description: Optional[str] = None
    created_by: str = "CEO"

# Funciones de BD
def get_db():
    conn = psycopg2.connect(DATABASE_URL, cursor_factory=RealDictCursor)
    try:
        return conn
    except Exception:
        conn.close()
        raise

@app.get("/health")
async def health():
    return {"status": "online", "version": "1.0.0", "timestamp": datetime.now().isoformat()}

@app.get("/api/v1/stats")
async def get_stats():
    """Obtiene estadísticas del día"""
    conn = get_db()
    try:
        cur = conn.cursor()
        cur.execute("""
            SELECT 
                COUNT(*) as total,
                COUNT(*) FILTER (WHERE status = 'pending_review') as pending,
                COUNT(*) FILTER (WHERE status = 'success') as success,
                COUNT(*) FILTER (WHERE status = 'error') as errors
            FROM marketing_engine.agent_results
            WHERE generated_at >= CURRENT_DATE
        """)
        result = cur.fetchone()
        return dict(result)
    finally:
        conn.close()

@app.get("/api/v1/prompts")
async def get_prompts(agent_type: Optional[str] = None, brand: Optional[str] = None):
    """Obtiene prompts desde la BD"""
    conn = get_db()
    try:
        cur = conn.cursor()
        query = "SELECT * FROM marketing_engine.agent_prompts WHERE is_active = true"
        params = []
        if agent_type:
            query += " AND agent_type = %s"
            params.append(agent_type)
        if brand:
            query += " AND (brand = %s OR brand IS NULL)"
            params.append(brand)
        cur.execute(query, params)
        results = cur.fetchall()
        return results
    finally:
        conn.close()

@app.post("/api/v1/prompts")
async def create_prompt(prompt: PromptCreate):
    """Crea un nuevo prompt"""
    conn = get_db()
    try:
        cur = conn.cursor()
        cur.execute("""
            INSERT INTO marketing_engine.agent_prompts 
            (agent_type, brand, style, prompt_text, created_by)
            VALUES (%s, %s, %s, %s, %s)
            RETURNING id
        """, (prompt.agent_type, prompt.brand, prompt.style, prompt.prompt_text, prompt.created_by))
        conn.commit()
        return {"id": cur.fetchone()['id'], "status": "created"}
    except Exception as e:
        conn.rollback()
        raise HTTPException(status_code=400, detail=str(e))
    finally:
        conn.close()

@app.get("/api/v1/references")
async def get_references(agent_type: Optional[str] = None, brand: Optional[str] = None):
    """Obtiene referencias de imágenes"""
    conn = get_db()
    try:
        cur = conn.cursor()
        query = "SELECT * FROM marketing_engine.reference_images WHERE is_active = true"
        params = []
        if agent_type:
            query += " AND agent_type = %s"
            params.append(agent_type)
        if brand:
            query += " AND brand = %s"
            params.append(brand)
        cur.execute(query, params)
        results = cur.fetchall()
        return results
    finally:
        conn.close()

@app.post("/api/v1/references")
async def create_reference(ref: ReferenceCreate):
    """Crea una nueva referencia"""
    conn = get_db()
    try:
        cur = conn.cursor()
        cur.execute("""
            INSERT INTO marketing_engine.reference_images 
            (agent_type, brand, style, storage_url, description, created_by)
            VALUES (%s, %s, %s, %s, %s, %s)
            RETURNING id
        """, (ref.agent_type, ref.brand, ref.style, ref.storage_url, ref.description, ref.created_by))
        conn.commit()
        return {"id": cur.fetchone()['id'], "status": "created"}
    except Exception as e:
        conn.rollback()
        raise HTTPException(status_code=400, detail=str(e))
    finally:
        conn.close()

@app.get("/api/v1/results")
async def get_results(limit: int = 20):
    """Obtiene resultados recientes"""
    conn = get_db()
    try:
        cur = conn.cursor()
        cur.execute("""
            SELECT * FROM marketing_engine.agent_results 
            ORDER BY generated_at DESC LIMIT %s
        """, (limit,))
        results = cur.fetchall()
        return results
    finally:
        conn.close()

@app.post("/api/v1/command")
async def execute_command(cmd: CommandRequest):
    """Ejecuta un comando (simulado - en producción dispararía agentes)"""
    conn = get_db()
    try:
        cur = conn.cursor()
        # Registrar comando
        cur.execute("""
            INSERT INTO marketing_engine.agent_commands 
            (command, target_agent, parameters, status, created_by)
            VALUES (%s, %s, %s, 'running', %s)
            RETURNING id
        """, (cmd.command, cmd.target_agent, str(cmd.parameters), cmd.created_by))
        conn.commit()
        
        # Log
        cur.execute("""
            INSERT INTO marketing_engine.agent_logs (agent_type, action, level, message)
            VALUES (%s, 'command_received', 'INFO', %s)
        """, (cmd.target_agent or 'all', f"Command: {cmd.command} from {cmd.created_by}"))
        conn.commit()
        
        return {"status": "executed", "command_id": cur.fetchone()['id']}
    except Exception as e:
        conn.rollback()
        raise HTTPException(status_code=400, detail=str(e))
    finally:
        conn.close()

@app.get("/api/v1/logs")
async def get_logs(limit: int = 50):
    """Obtiene logs recientes"""
    conn = get_db()
    try:
        cur = conn.cursor()
        cur.execute("""
            SELECT * FROM marketing_engine.agent_logs 
            ORDER BY timestamp DESC LIMIT %s
        """, (limit,))
        results = cur.fetchall()
        return results
    finally:
        conn.close()

@app.get("/api/v1/schedule")
async def get_schedule():
    """Obtiene configuración de schedule"""
    conn = get_db()
    try:
        cur = conn.cursor()
        cur.execute("SELECT * FROM marketing_engine.agent_schedule WHERE is_active = true")
        results = cur.fetchall()
        return results
    finally:
        conn.close()

# Agente de Generación (simulado con Gemini)
@app.post("/api/v1/generate")
async def generate_content(agent_type: str, brand: str, style: str):
    """Genera contenido usando Gemini (simulación)"""
    try:
        # Obtener prompts
        conn = get_db()
        cur = conn.cursor()
        cur.execute("""
            SELECT prompt_text FROM marketing_engine.agent_prompts 
            WHERE agent_type = %s AND (brand = %s OR brand IS NULL) 
            AND is_active = true LIMIT 1
        """, (agent_type, brand))
        prompt_row = cur.fetchone()
        
        # Si no hay prompt, usar default
        base_prompt = prompt_row['prompt_text'] if prompt_row else f"Generate marketing content for {brand} in {style} style"
        
        # Generar con Gemini (simulado - en producción sería real)
        result = {
            "agent_type": agent_type,
            "brand": brand,
            "style": style,
            "status": "success",
            "prompt_used": base_prompt,
            "generated_at": datetime.now().isoformat()
        }
        
        if agent_type == 'imagegen':
            result["image_url"] = f"https://placeholder.com/{brand}-{style}.jpg"
        elif agent_type == 'copygen':
            result["copy_text"] = f"Marketing copy for {brand} - {style}"
        
        # Guardar resultado
        cur.execute("""
            INSERT INTO marketing_engine.agent_results 
            (agent_type, brand, style, status, image_url, copy_text, prompt_used)
            VALUES (%s, %s, %s, %s, %s, %s, %s)
        """, (agent_type, brand, style, 'success', result.get('image_url'), result.get('copy_text'), base_prompt))
        conn.commit()
        conn.close()
        
        return result
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8080)
EOF

echo "Archivos de API creados"