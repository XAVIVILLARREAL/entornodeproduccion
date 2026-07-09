const https = require('https');

const SUPABASE_URL = "https://full-supabase.xtremediagnostics.com";
const ANON_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A";

// Tablas a crear
const tables = [
    {
        name: 'erp_users',
        sql: `
            CREATE TABLE IF NOT EXISTS erp_users (
                id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
                username TEXT UNIQUE NOT NULL,
                password_hash TEXT NOT NULL,
                role TEXT DEFAULT 'user',
                session_time TEXT DEFAULT 'Semanal',
                photo_url TEXT,
                status TEXT DEFAULT 'active',
                created_at TIMESTAMPTZ DEFAULT NOW()
            );
        `
    },
    {
        name: 'erp_apps',
        sql: `
            CREATE TABLE IF NOT EXISTS erp_apps (
                id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
                name TEXT NOT NULL,
                webapp_url TEXT,
                document_url TEXT,
                editor_url TEXT,
                employee_webapp_url TEXT,
                employee_editor_url TEXT,
                description TEXT,
                permitted_users TEXT[] DEFAULT '{}',
                dev_link TEXT,
                is_native BOOLEAN DEFAULT false,
                status TEXT DEFAULT 'active',
                created_at TIMESTAMPTZ DEFAULT NOW()
            );
        `
    }
];

// Usuarios a crear
const usuarios = [
    { username: "CEO", password_hash: "Produccion1520-", role: "admin", session_time: "Ilimitada" },
    { username: "Valeria", password_hash: "departamentocomercial", role: "user", session_time: "Semanal" },
    { username: "Ivan", password_hash: "Ingenieria1234", role: "user", session_time: "Semanal" },
    { username: "Laura", password_hash: "Amor", role: "user", session_time: "Semanal" },
    { username: "Javier", password_hash: "envios", role: "user", session_time: "Semanal" },
    { username: "Jona", password_hash: "Sistemas1234", role: "user", session_time: "Semanal" },
];

function makeRequest(method, path, data = null) {
    return new Promise((resolve, reject) => {
        const body = data ? JSON.stringify(data) : null;
        
        const options = {
            hostname: new URL(SUPABASE_URL).hostname,
            port: 443,
            path,
            method,
            headers: {
                'apikey': ANON_KEY,
                'Authorization': `Bearer ${ANON_KEY}`,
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
    console.log("🔧 Creando tablas del sistema ERP...\n");
    
    for (const table of tables) {
        console.log(`📦 Creando tabla ${table.name}...`);
        // Usar RPC para ejecutar SQL
        const result = await makeRequest('POST', '/rest/v1/rpc/exec', {
            sql: table.sql
        });
        
        if (result.status >= 200 && result.status < 300) {
            console.log(`  ✅ Tabla ${table.name} creada`);
        } else {
            console.log(`  ⚠️  ${JSON.stringify(result.body)}`);
            // Intentar con policy
            console.log(`  Intentando con GRANT...`);
            const grant = await makeRequest('POST', '/rest/v1/rpc/exec', {
                sql: `GRANT ALL ON ${table.name} TO web_anon;`
            });
            console.log(`  ${grant.status >= 200 ? '✅' : '❌'} GRANT`);
        }
    }
    
    console.log("\n👥 Insertando usuarios...\n");
    
    for (const user of usuarios) {
        const exists = await makeRequest('GET', `/rest/v1/erp_users?username=eq.${user.username}&select=id`);
        if ((exists.body || []).length > 0) {
            console.log(`⚠️  ${user.username}: Ya existe`);
            // Actualizar contraseña
            const update = await makeRequest('PATCH', `/rest/v1/erp_users?username=eq.${user.username}`, {
                password_hash: user.password_hash,
                role: user.role,
                session_time: user.session_time
            });
            if (update.status >= 200) {
                console.log(`  ✅ Contraseña actualizada`);
            }
        } else {
            const result = await makeRequest('POST', '/rest/v1/erp_users', user);
            if (result.status >= 200 && result.status < 300) {
                console.log(`✅ ${user.username}: Insertado`);
            } else {
                console.log(`❌ ${user.username}: ${JSON.stringify(result.body)}`);
            }
        }
    }
    
    console.log("\n✅ Proceso completado!");
}

main().catch(console.error);
