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
    // 1. Agregar columnas faltantes
    console.log('1. Agregando columnas a erp_users...');
    const cols = [
        'ALTER TABLE erp_users ADD COLUMN IF NOT EXISTS status TEXT DEFAULT \'active\'',
        'ALTER TABLE erp_users ADD COLUMN IF NOT EXISTS photo_url TEXT',
        'ALTER TABLE erp_users ADD COLUMN IF NOT EXISTS created_at TIMESTAMPTZ DEFAULT NOW()'
    ];
    
    for (const col of cols) {
        const r = await cmd('docker exec supabase-full-db-motor psql -U postgres -d postgres -c "' + col + '"');
        console.log('   ' + (r.code === 0 ? 'OK: ' + col.substring(0, 40) : 'ERR'));
    }
    
    // 2. Insertar usuarios
    console.log('\n2. Insertando usuarios...');
    const users = [
        { n: 'Valeria', p: 'departamentocomercial' },
        { n: 'Ivan', p: 'Ingenieria1234' },
        { n: 'Laura', p: 'Amor' },
        { n: 'Javier', p: 'envios' },
        { n: 'Jona', p: 'Sistemas1234' }
    ];
    
    for (const u of users) {
        const hexN = Buffer.from(u.n).toString('hex');
        const hexP = Buffer.from(u.p).toString('hex');
        
        // Query simple sin status para evitar problemas
        const q = 'docker exec supabase-full-db-motor psql -U postgres -d postgres -c "INSERT INTO erp_users (username, password_hash, role, session_time) SELECT decode(\'' + hexN + '\', \'hex\'), decode(\'' + hexP + '\', \'hex\'), \'user\', \'Semanal\' ON CONFLICT (username) DO UPDATE SET password_hash = EXCLUDED.password_hash"';
        
        const r = await cmd(q);
        if (r.code === 0) {
            console.log('   ' + u.n + ': OK');
        } else {
            console.log('   ' + u.n + ': ERR - ' + (r.stderr || '').substring(0, 50));
        }
    }
    
    // 3. Verificar
    console.log('\n3. Verificando...');
    const v = await cmd('docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT username, role FROM erp_users ORDER BY username"');
    console.log('   Resultado:', (v.stdout || v.raw || '').substring(0, 300));
}

main().catch(console.error);
