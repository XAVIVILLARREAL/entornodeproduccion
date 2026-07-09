const https = require('https');

const MCP_URL = "https://mcp-server.xtremediagnostics.com";
const API_KEY = "xtreme-god-v3-8f2d9a1b4c";
const SUPABASE_URL = "https://full-supabase.xtremediagnostics.com";
const ANON_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A";

// Usuarios a crear
const usuarios = [
    { username: "CEO", password_hash: "Produccion1520-", role: "admin", session_time: "Ilimitada" },
    { username: "Valeria", password_hash: "departamentocomercial", role: "user", session_time: "Semanal" },
    { username: "Ivan", password_hash: "Ingenieria1234", role: "user", session_time: "Semanal" },
    { username: "Laura", password_hash: "Amor", role: "user", session_time: "Semanal" },
    { username: "Javier", password_hash: "envios", role: "user", session_time: "Semanal" },
    { username: "Jona", password_hash: "Sistemas1234", role: "user", session_time: "Semanal" },
];

function makeRequest(url, method = 'GET', data = null) {
    return new Promise((resolve, reject) => {
        const body = data ? JSON.stringify(data) : null;
        const parsedUrl = new URL(url);
        
        const options = {
            hostname: parsedUrl.hostname,
            port: 443,
            path: parsedUrl.pathname + parsedUrl.search,
            method,
            headers: {
                'X-API-Key': API_KEY,
                'Content-Type': 'application/json'
            }
        };

        if (body) {
            options.headers['Content-Length'] = Buffer.byteLength(body);
        }

        const req = https.request(options, (res) => {
            let responseBody = '';
            res.on('data', chunk => responseBody += chunk);
            res.on('end', () => {
                try {
                    const result = JSON.parse(responseBody);
                    resolve({ status: res.statusCode, body: result });
                } catch (e) {
                    resolve({ status: res.statusCode, body: responseBody });
                }
            });
        });

        req.on('error', reject);
        if (body) req.write(body);
        req.end();
    });
}

async function main() {
    console.log("🔧 Verificando tablas...\n");
    
    // 1. Crear tabla erp_users
    console.log("📦 Creando tabla erp_users...");
    const createUsers = await makeRequest(`${MCP_URL}/shell/exec?cmd=${encodeURIComponent(
        `psql -U admin -d xtreme_db -c "CREATE TABLE IF NOT EXISTS erp_users (id UUID DEFAULT gen_random_uuid() PRIMARY KEY, username TEXT UNIQUE NOT NULL, password_hash TEXT NOT NULL, role TEXT DEFAULT 'user', session_time TEXT DEFAULT 'Semanal', photo_url TEXT, status TEXT DEFAULT 'active', created_at TIMESTAMPTZ DEFAULT NOW());"`
    )}`);
    console.log("  Resultado:", JSON.stringify(createUsers.body));
    
    // 2. Crear tabla erp_apps
    console.log("\n📦 Creando tabla erp_apps...");
    const createApps = await makeRequest(`${MCP_URL}/shell/exec?cmd=${encodeURIComponent(
        `psql -U admin -d xtreme_db -c "CREATE TABLE IF NOT EXISTS erp_apps (id UUID DEFAULT gen_random_uuid() PRIMARY KEY, name TEXT NOT NULL, webapp_url TEXT, document_url TEXT, editor_url TEXT, employee_webapp_url TEXT, employee_editor_url TEXT, description TEXT, permitted_users TEXT[] DEFAULT '{}', dev_link TEXT, is_native BOOLEAN DEFAULT false, status TEXT DEFAULT 'active', created_at TIMESTAMPTZ DEFAULT NOW());"`
    )}`);
    console.log("  Resultado:", JSON.stringify(createApps.body));
    
    // 3. Dar permisos
    console.log("\n🔑 Dando permisos a web_anon...");
    const grantUsers = await makeRequest(`${MCP_URL}/shell/exec?cmd=${encodeURIComponent(
        `psql -U admin -d xtreme_db -c "GRANT ALL ON erp_users TO web_anon;"`
    )}`);
    const grantApps = await makeRequest(`${MCP_URL}/shell/exec?cmd=${encodeURIComponent(
        `psql -U admin -d xtreme_db -c "GRANT ALL ON erp_apps TO web_anon;"`
    )}`);
    console.log("  Permisos dados");
    
    // 4. Insertar usuarios
    console.log("\n👥 Insertando usuarios...");
    for (const user of usuarios) {
        const insertResult = await makeRequest(`${MCP_URL}/shell/exec?cmd=${encodeURIComponent(
            `psql -U admin -d xtreme_db -c "INSERT INTO erp_users (username, password_hash, role, session_time, status) VALUES ('${user.username}', '${user.password_hash}', '${user.role}', '${user.session_time}', 'active') ON CONFLICT (username) DO UPDATE SET password_hash = '${user.password_hash}', role = '${user.role}', session_time = '${user.session_time}';"`
        )}`);
        
        if (insertResult.body && insertResult.body.output) {
            console.log(`✅ ${user.username}: ${insertResult.body.output}`);
        } else {
            console.log(`✅ ${user.username}: Insertado/Actualizado`);
        }
    }
    
    console.log("\n✅ Proceso completado!");
}

main().catch(console.error);
