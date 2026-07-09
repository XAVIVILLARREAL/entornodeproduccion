const https = require('https');
const API = 'xtreme-god-v3-8f2d9a1b4c';

function cmd(c) {
    return new Promise((resolve) => {
        const url = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + encodeURIComponent(c);
        const req = https.get(url, { headers: { 'X-API-Key': API } }, (res) => {
            let d = '';
            res.on('data', x => d += x);
            res.on('end', () => {
                try { resolve(JSON.parse(d)); } catch (e) { resolve({ raw: d }); }
            });
        });
        req.on('error', e => resolve({ error: e.message }));
    });
}

async function main() {
    // 1. Verificar Inventario y Productos
    console.log('=== VERIFICANDO ESTADO ===');
    const v = await cmd('docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT name, permitted_users FROM erp_apps WHERE name = \'Inventario\' OR name = \'Productos\'"');
    console.log('Resultado:', v.stdout || v.raw || JSON.stringify(v));
    
    // 2. Crear Productos si no existe
    const exist = await cmd('docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT id FROM erp_apps WHERE name = \'Productos\'"');
    if (!exist.stdout || !exist.stdout.includes('1 row')) {
        console.log('Creando app Productos...');
        const create = await cmd('docker exec supabase-full-db-motor psql -U postgres -d postgres -c "INSERT INTO erp_apps (name, description, permitted_users) VALUES (\'Productos\', \'Edicion de productos del catalogo\', ARRAY[\'Ivan\', \'CEO\'])"');
        console.log('Creado:', create.code === 0 ? 'OK' : create.stderr);
    } else {
        console.log('Productos ya existe');
    }
    
    // 3. Verificar final
    console.log('\n=== ESTADO FINAL ===');
    const final = await cmd('docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT name, permitted_users FROM erp_apps WHERE name IN (\'Inventario\', \'Productos\')"');
    console.log(final.stdout || final.raw || JSON.stringify(final));
}

main().catch(console.error);
