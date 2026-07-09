const https = require('https');

const MCP_URL = "https://mcp-server.xtremediagnostics.com";
const API_KEY = "xtreme-god-v3-8f2d9a1b4c";

// Usuarios a crear
const usuarios = [
    { username: "CEO", password_hash: "Produccion1520-", role: "admin", session_time: "Ilimitada" },
    { username: "Valeria", password_hash: "departamentocomercial", role: "user", session_time: "Semanal" },
    { username: "Ivan", password_hash: "Ingenieria1234", role: "user", session_time: "Semanal" },
    { username: "Laura", password_hash: "Amor", role: "user", session_time: "Semanal" },
    { username: "Javier", password_hash: "envios", role: "user", session_time: "Semanal" },
    { username: "Jona", password_hash: "Sistemas1234", role: "user", session_time: "Semanal" },
];

function makeRequest(url) {
    return new Promise((resolve, reject) => {
        const parsedUrl = new URL(url);
        
        const options = {
            hostname: parsedUrl.hostname,
            port: 443,
            path: parsedUrl.pathname + parsedUrl.search,
            method: 'GET',
            headers: {
                'X-API-Key': API_KEY
            }
        };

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
        req.end();
    });
}

async function main() {
    console.log("🔧 Verificando tablas en supabase-full-db-motor...\n");
    
    // 1. Verificar tablas existentes
    const tables = await makeRequest(`${MCP_URL}/shell/exec?cmd=${encodeURIComponent(
        "docker exec supabase-full-db-motor psql -U postgres -d postgres -c \"SELECT tablename FROM pg_tables WHERE schemaname='public' ORDER BY tablename;\""
    )}`);
    console.log("Tablas:", JSON.stringify(tables.body));
    
    // 2. Verificar si erp_users existe
    const erpUsers = await makeRequest(`${MCP_URL}/shell/exec?cmd=${encodeURIComponent(
        "docker exec supabase-full-db-motor psql -U postgres -d postgres -c \"SELECT * FROM erp_users LIMIT 5;\""
    )}`);
    console.log("\nerp_users:", erpUsers.body);
    
    // 3. Crear tabla si no existe
    const createTable = await makeRequest(`${MCP_URL}/shell/exec?cmd=${encodeURIComponent(
        "docker exec supabase-full-db-motor psql -U postgres -d postgres -c \"CREATE TABLE IF NOT EXISTS erp_users (id UUID DEFAULT gen_random_uuid() PRIMARY KEY, username TEXT UNIQUE NOT NULL, password_hash TEXT NOT NULL, role TEXT DEFAULT 'user', session_time TEXT DEFAULT 'Semanal', photo_url TEXT, status TEXT DEFAULT 'active', created_at TIMESTAMPTZ DEFAULT NOW());\""
    )}`);
    console.log("\nCrear tabla erp_users:", createTable.body);
    
    // 4. Crear tabla erp_apps
    const createApps = await makeRequest(`${MCP_URL}/shell/exec?cmd=${encodeURIComponent(
        "docker exec supabase-full-db-motor psql -U postgres -d postgres -c \"CREATE TABLE IF NOT EXISTS erp_apps (id UUID DEFAULT gen_random_uuid() PRIMARY KEY, name TEXT NOT NULL, webapp_url TEXT, document_url TEXT, editor_url TEXT, employee_webapp_url TEXT, employee_editor_url TEXT, description TEXT, permitted_users TEXT[] DEFAULT '{}', dev_link TEXT, is_native BOOLEAN DEFAULT false, status TEXT DEFAULT 'active', created_at TIMESTAMPTZ DEFAULT NOW());\""
    )}`);
    console.log("Crear tabla erp_apps:", createApps.body);
    
    // 5. Dar permisos
    await makeRequest(`${MCP_URL}/shell/exec?cmd=${encodeURIComponent(
        "docker exec supabase-full-db-motor psql -U postgres -d postgres -c \"GRANT ALL ON erp_users TO web_anon; GRANT ALL ON erp_users_id_seq TO web_anon;\""
    )});
    await makeRequest(`${MCP_URL}/shell/exec?cmd=${encodeURIComponent(
        "docker exec supabase-full-db-motor psql -U postgres -d postgres -c \"GRANT ALL ON erp_apps TO web_anon; GRANT ALL ON erp_apps_id_seq TO web_anon;\""
    )});
    console.log("\nPermisos dados");
    
    // 6. Insertar usuarios
    console.log("\n👥 Insertando usuarios...\n");
    for (const user of usuarios) {
        const insert = await makeRequest(`${MCP_URL}/shell/exec?cmd=${encodeURIComponent(
            `docker exec supabase-full-db-motor psql -U postgres -d postgres -c "INSERT INTO erp_users (username, password_hash, role, session_time, status) VALUES ('${user.username}', '${user.password_hash}', '${user.role}', '${user.session_time}', 'active') ON CONFLICT (username) DO UPDATE SET password_hash = '${user.password_hash}', role = '${user.role}', session_time = '${user.session_time}';"`
        )}`);
        
        if (insert.body && insert.body.code === 0) {
            console.log(`✅ ${user.username}: Insertado`);
        } else {
            console.log(`⚠️  ${user.username}: ${JSON.stringify(insert.body)}`);
        }
    }
    
    // 7. Verificar resultado
    const verify = await makeRequest(`${MCP_URL}/shell/exec?cmd=${encodeURIComponent(
        "docker exec supabase-full-db-motor psql -U postgres -d postgres -c \"SELECT username, role, session_time FROM erp_users ORDER BY username;\""
    )}`);
    console.log("\n📋 Resultado final:");
    console.log(JSON.stringify(verify.body, null, 2));
    
    // 8. Recargar schema
    console.log("\n🔄 Recargando schema de PostgREST...");
    const reload = await makeRequest(`${MCP_URL}/shell/exec?cmd=${encodeURIComponent(
        "docker exec supabase-full-db-motor psql -U postgres -d postgres -c \"NOTIFY pgrst, 'reload schema';\""
    )}`);
    console.log("Schema recargado");
    
    console.log("\n✅ Proceso completado!");
}

main().catch(console.error);
