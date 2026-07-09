#!/bin/bash
# Deploy Marketing Engine al servidor

# 1. Crear directorio
curl -k "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=mkdir%20-p%20%2Froot%2Fmarketing-engine" -H "X-API-Key: xtreme-god-v3-8f2d9a1b4c"

# 2. Crear requirements.txt
cat > /tmp/requirements.txt << 'EOF'
fastapi==0.109.0
uvicorn==0.27.0
psycopg2-binary==2.9.9
google-generativeai==0.8.5
pydantic==2.5.3
python-dotenv==1.0.0
langgraph==0.0.48
langchain-core==0.1.52
EOF

# 3. Crear config.py
cat > /tmp/config.py << 'EOF'
import os

# Google AI API
GOOGLE_API_KEY = os.getenv("GOOGLE_API_KEY", "AIzaSyBWwZlBn6MU-RXzIDGGU4ZyYEgkT_fDpVM")

# Database
DATABASE_URL = os.getenv(
    "DATABASE_URL",
    "postgresql://postgres:postgres123@marketing_db:5432/postgres"
)

# Supabase (para conectar con ERP)
SUPABASE_URL = "https://tvctrfxolwnydgudlciz.supabase.co"
SUPABASE_ANON_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InR2Y3RyZnhvbHdueWRndWRsY2l6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3MDkxMjA2NTMsImV4cCI6MjAyNDg5NjY1M30.2XZv1j6b3KJQWQsL7h0L5z3Z3qS9h2D4E6F8G9H0I1"
EOF

# 4. Crear database.py
cat > /tmp/database.py << 'EOF'
import psycopg2
from psycopg2.extras import RealDictCursor
from contextlib import contextmanager
from config import DATABASE_URL

@contextmanager
def get_db_connection():
    conn = psycopg2.connect(DATABASE_URL, cursor_factory=RealDictCursor)
    try:
        yield conn
    finally:
        conn.close()

@contextmanager
def get_db_cursor():
    with get_db_connection() as conn:
        cursor = conn.cursor()
        try:
            yield cursor
            conn.commit()
        except Exception as e:
            conn.rollback()
            raise e
        finally:
            cursor.close()

def init_database():
    """Inicializa las tablas del marketing engine"""
    with get_db_cursor() as cursor:
        # Tabla de itinerarios
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS marketing_engine.agent_prompts (
                id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
                agent_type VARCHAR(50) NOT NULL,
                brand VARCHAR(50),
                style VARCHAR(50),
                prompt_text TEXT NOT NULL,
                is_active BOOLEAN DEFAULT true,
                created_by VARCHAR(100),
                created_at TIMESTAMP DEFAULT NOW(),
                updated_at TIMESTAMP DEFAULT NOW()
            )
        """)
        
        # Tabla de referencias
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS marketing_engine.reference_images (
                id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
                agent_type VARCHAR(50) NOT NULL,
                brand VARCHAR(50),
                style VARCHAR(50),
                storage_url TEXT NOT NULL,
                original_filename VARCHAR(255),
                description TEXT,
                is_active BOOLEAN DEFAULT true,
                created_by VARCHAR(100),
                created_at TIMESTAMP DEFAULT NOW()
            )
        """)
        
        # Tabla de resultados
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS marketing_engine.agent_results (
                id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
                task_id UUID,
                agent_type VARCHAR(50) NOT NULL,
                brand VARCHAR(50),
                style VARCHAR(50),
                status VARCHAR(20) DEFAULT 'pending_review',
                image_url TEXT,
                copy_text TEXT,
                prompt_used TEXT,
                generated_at TIMESTAMP DEFAULT NOW(),
                error_message TEXT
            )
        """)
        
        # Tabla de schedule
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS marketing_engine.agent_schedule (
                id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
                agent_type VARCHAR(50) NOT NULL,
                frequency VARCHAR(20) DEFAULT 'daily',
                schedule_time VARCHAR(10) DEFAULT '06:00',
                schedule_days VARCHAR[] DEFAULT ARRAY['Monday','Tuesday','Wednesday','Thursday','Friday'],
                brands VARCHAR[] DEFAULT ARRAY['nexIQ','caterpillar','johndeere','case'],
                is_active BOOLEAN DEFAULT true,
                last_run TIMESTAMP,
                next_run TIMESTAMP,
                total_runs INTEGER DEFAULT 0,
                created_at TIMESTAMP DEFAULT NOW()
            )
        """)
        
        # Tabla de logs
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS marketing_engine.agent_logs (
                id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
                agent_type VARCHAR(50),
                action VARCHAR(100),
                level VARCHAR(20) DEFAULT 'INFO',
                message TEXT,
                timestamp TIMESTAMP DEFAULT NOW()
            )
        """)
        
        # Tabla de comandos
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS marketing_engine.agent_commands (
                id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
                command VARCHAR(50) NOT NULL,
                target_agent VARCHAR(50),
                parameters JSONB,
                status VARCHAR(20) DEFAULT 'pending',
                created_by VARCHAR(100),
                created_at TIMESTAMP DEFAULT NOW(),
                executed_at TIMESTAMP
            )
        """)

def get_prompts(agent_type: str = None, brand: str = None):
    """Obtiene prompts desde la BD"""
    with get_db_connection() as conn:
        cursor = conn.cursor(cursor_factory=RealDictCursor)
        query = "SELECT * FROM marketing_engine.agent_prompts WHERE is_active = true"
        params = []
        if agent_type:
            query += " AND agent_type = %s"
            params.append(agent_type)
        if brand:
            query += " AND (brand = %s OR brand IS NULL)"
            params.append(brand)
        cursor.execute(query, params)
        return cursor.fetchall()

def get_references(agent_type: str = None, brand: str = None, style: str = None):
    """Obtiene referencias desde la BD"""
    with get_db_connection() as conn:
        cursor = conn.cursor(cursor_factory=RealDictCursor)
        query = "SELECT * FROM marketing_engine.reference_images WHERE is_active = true"
        params = []
        if agent_type:
            query += " AND agent_type = %s"
            params.append(agent_type)
        if brand:
            query += " AND brand = %s"
            params.append(brand)
        if style:
            query += " AND style = %s"
            params.append(style)
        cursor.execute(query, params)
        return cursor.fetchall()

def save_result(agent_type: str, brand: str, style: str, image_url: str = None, copy_text: str = None, status: str = 'success'):
    """Guarda resultado de generación"""
    with get_db_cursor() as cursor:
        cursor.execute("""
            INSERT INTO marketing_engine.agent_results 
            (agent_type, brand, style, image_url, copy_text, status)
            VALUES (%s, %s, %s, %s, %s, %s)
        """, (agent_type, brand, style, image_url, copy_text, status))

def log_action(agent_type: str, action: str, level: str = 'INFO', message: str = ''):
    """Registra una acción en logs"""
    with get_db_cursor() as cursor:
        cursor.execute("""
            INSERT INTO marketing_engine.agent_logs (agent_type, action, level, message)
            VALUES (%s, %s, %s, %s)
        """, (agent_type, action, level, message))
EOF

echo "Archivos base creados"