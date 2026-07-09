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
    console.log('=== AGREGANDO INVENTARIO A IVAN ===\n');
    
    // 1. Ver todas las apps
    console.log('1. Apps disponibles:');
    const apps = await cmd("docker exec supabase-full-db-motor psql -U postgres -d postgres -c \"SELECT id, name FROM erp_apps ORDER BY name\"");
    console.log(apps.stdout || apps.raw || 'Sin output');
    
    // 2. Verificar estado actual de permisos
    console.log('\n2. Permisos actuales:');
    const perms = await cmd("docker exec supabase-full-db-motor psql -U postgres -d postgres -c \"SELECT name, permitted_users FROM erp_apps ORDER BY name\"");
    console.log(perms.stdout || perms.raw || 'Sin output');
    
    // 3. Agregar Ivan a TODAS las apps
    console.log('\n3. Agregando Ivan a todas las apps...');
    const addAll = await cmd("docker exec supabase-full-db-motor psql -U postgres -d postgres -c \"UPDATE erp_apps SET permitted_users = permitted_users || ARRAY['Ivan'] WHERE NOT ('Ivan' = ANY(permitted_users))\"");
    console.log('Resultado:', addAll.code === 0 ? 'OK' : (addAll.stderr || addAll.error || 'Error'));
    
    // 4. Verificar cambios
    console.log('\n4. Permisos después:');
    const final = await cmd("docker exec supabase-full-db-motor psql -U postgres -d postgres -c \"SELECT name, permitted_users FROM erp_apps ORDER BY name\"");
    console.log(final.stdout || final.raw || 'Sin output');
}

main().catch(console.error);
