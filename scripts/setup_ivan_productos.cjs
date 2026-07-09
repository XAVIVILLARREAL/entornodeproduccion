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
    console.log('=== CONFIGURANDO PERMISOS DE IVAN ===\n');
    
    // 1. Ver estado actual de Ivan
    console.log('1. Apps con Ivan actualmente:');
    const before = await cmd("docker exec supabase-full-db-motor psql -U postgres -d postgres -c \"SELECT name, permitted_users FROM erp_apps WHERE 'Ivan' = ANY(permitted_users)\"");
    console.log(before.stdout || before.raw || 'Sin output');
    
    // 2. Quitar Ivan de Inventario
    console.log('\n2. Quitando Ivan de Inventario...');
    const remove = await cmd("docker exec supabase-full-db-motor psql -U postgres -d postgres -c \"UPDATE erp_apps SET permitted_users = array_remove(permitted_users, 'Ivan') WHERE name = 'Inventario'\"");
    console.log('Resultado:', remove.code === 0 ? 'OK' : (remove.stderr || remove.error || 'Error'));
    
    // 3. Agregar Productos a erp_apps si no existe
    console.log('\n3. Verificando si existe app Productos...');
    const exist = await cmd("docker exec supabase-full-db-motor psql -U postgres -d postgres -c \"SELECT id FROM erp_apps WHERE name = 'Productos'\"");
    const hasProduct = exist.stdout && exist.stdout.includes('1 row');
    
    if (!hasProduct) {
        console.log('   Creando app Productos...');
        const create = await cmd("docker exec supabase-full-db-motor psql -U postgres -d postgres -c \"INSERT INTO erp_apps (name, description, icon, permitted_users) VALUES ('Productos', 'Edición de productos del catálogo', 'Package', ARRAY['Ivan', 'CEO'])\"");
        console.log('   Creada:', create.code === 0 ? 'OK' : (create.stderr || create.error || 'Error'));
    } else {
        console.log('   Productos ya existe, agregando Ivan...');
        const add = await cmd("docker exec supabase-full-db-motor psql -U postgres -d postgres -c \"UPDATE erp_apps SET permitted_users = permitted_users || ARRAY['Ivan'] WHERE name = 'Productos' AND NOT ('Ivan' = ANY(permitted_users))\"");
        console.log('   Agregado:', add.code === 0 ? 'OK' : (add.stderr || add.error || 'Error'));
    }
    
    // 4. Verificar resultado final
    console.log('\n4. Estado final de Ivan:');
    const after = await cmd("docker exec supabase-full-db-motor psql -U postgres -d postgres -c \"SELECT name, permitted_users FROM erp_apps WHERE 'Ivan' = ANY(permitted_users) ORDER BY name\"");
    console.log(after.stdout || after.raw || 'Sin output');
    
    // 5. Verificar que NO esté en Inventario
    console.log('\n5. Verificando que Ivan NO esté en Inventario:');
    const invCheck = await cmd("docker exec supabase-full-db-motor psql -U postgres -d postgres -c \"SELECT permitted_users FROM erp_apps WHERE name = 'Inventario'\"");
    console.log(invCheck.stdout || invCheck.raw || 'Sin output');
}

main().catch(console.error);
