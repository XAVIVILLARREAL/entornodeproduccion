const https = require('https');

const SUPABASE_URL = "https://full-supabase.xtremediagnostics.com";
const ANON_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A";

const usuarios = [
    { username: "Valeria", password_hash: "departamentocomercial" },
    { username: "Ivan", password_hash: "Ingenieria1234" },
    { username: "Laura", password_hash: "Amor" },
    { username: "Javier", password_hash: "envios" },
    { username: "Jona", password_hash: "Sistemas1234" },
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
                'Content-Type': 'application/json',
                'Prefer': 'return=representation'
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
    console.log("Verificando usuarios existentes...\n");
    const existing = await makeRequest('GET', '/erp_users?order=username');
    console.log(`Usuarios actuales (${(existing.body || []).length}):`);
    (existing.body || []).forEach(u => {
        console.log(`  - ${u.username} (${u.role})`);
    });
    
    console.log("\nInsertando nuevos usuarios...\n");
    for (const user of usuarios) {
        // Verificar si ya existe
        const exists = await makeRequest('GET', `/erp_users?username=eq.${user.username}&select=username`);
        if ((exists.body || []).length > 0) {
            console.log(`⚠️  ${user.username}: Ya existe, actualizando contraseña...`);
            const data = {
                password_hash: user.password_hash,
                role: "user",
                session_time: "Semanal"
            };
            const result = await makeRequest('PATCH', `/erp_users?username=eq.${user.username}`, data);
            if (result.status >= 200 && result.status < 300) {
                console.log(`  ✅ Contraseña actualizada`);
            } else {
                console.log(`  ❌ Error: ${JSON.stringify(result.body)}`);
            }
        } else {
            console.log(`➕ Insertando ${user.username}...`);
            const data = {
                username: user.username,
                password_hash: user.password_hash,
                role: "user",
                session_time: "Semanal"
            };
            const result = await makeRequest('POST', '/erp_users', data);
            if (result.status >= 200 && result.status < 300) {
                console.log(`  ✅ Insertado correctamente`);
            } else {
                console.log(`  ❌ Error ${result.status}: ${JSON.stringify(result.body)}`);
            }
        }
    }
    
    console.log("\nVerificando resultado final...\n");
    const final = await makeRequest('GET', '/erp_users?order=username');
    console.log(`Total de usuarios (${(final.body || []).length}):`);
    (final.body || []).forEach(u => {
        console.log(`  - ${u.username} (${u.role})`);
    });
    
    console.log("\n✅ Proceso completado!");
}

main();
