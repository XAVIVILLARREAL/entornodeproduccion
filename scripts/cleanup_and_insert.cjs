const https = require('https');
const MCP = 'https://mcp-server.xtremediagnostics.com';
const API = 'xtreme-god-v3-8f2d9a1b4c';

function cmd(command) {
    return new Promise((resolve) => {
        const url = MCP + '/shell/exec?cmd=' + encodeURIComponent(command);
        const req = https.get(url, { headers: { 'X-API-Key': API } }, (res) => {
            let d = '';
            res.on('data', x => d += x);
            res.on('end', () => {
                try {
                    resolve(JSON.parse(d));
                } catch (e) {
                    resolve({ raw: d });
                }
            });
        });
        req.on('error', e => resolve({ error: e.message }));
    });
}

async function main() {
    // 1. Limpiar usuarios con formato hexadecimal incorrecto
    console.log('1. Limpiando usuarios incorrectos...');
    const hexUsers = ['\\x4976616e', '\\x4a6176696572', '\\x4a6f6e61', '\\x4c61757261', '\\x56616c65726961'];
    for (const u of hexUsers) {
        await cmd('docker exec supabase-full-db-motor psql -U postgres -d postgres -c "DELETE FROM erp_users WHERE username = E\'' + u + '\'"');
        console.log('   Limpiado:', u);
    }
    
    // 2. Insertar usuarios correctamente usando texto plano
    console.log('\n2. Insertando usuarios correctamente...');
    const users = [
        { n: 'Valeria', p: 'departamentocomercial' },
        { n: 'Ivan', p: 'Ingenieria1234' },
        { n: 'Laura', p: 'Amor' },
        { n: 'Javier', p: 'envios' },
        { n: 'Jona', p: 'Sistemas1234' }
    ];
    
    for (const u of users) {
        // Usar E'' para escape PostgreSQL
        const q = 'docker exec supabase-full-db-motor psql -U postgres -d postgres -c "INSERT INTO erp_users (username, password_hash, role, session_time) VALUES (E\'' + u.n.replace(/'/g, "''") + '\', E\'' + u.p.replace(/'/g, "''") + '\', \'user\', \'Semanal\') ON CONFLICT (username) DO UPDATE SET password_hash = E\'' + u.p.replace(/'/g, "''") + '\', role = \'user\', session_time = \'Semanal\'"';
        
        const r = await cmd(q);
        if (r.code === 0) {
            console.log('   ' + u.n + ': OK');
        } else {
            console.log('   ' + u.n + ': ERR - ' + (r.stderr || '').substring(0, 100));
        }
    }
    
    // 3. Verificar
    console.log('\n3. Verificando...');
    const v = await cmd('docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT username, role FROM erp_users ORDER BY username"');
    console.log((v.stdout || v.raw || '').substring(0, 500));
}

main().catch(console.error);
