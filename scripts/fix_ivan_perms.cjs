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
                try { resolve(JSON.parse(d)); } catch (e) { resolve({ raw: d }); }
            });
        });
        req.on('error', e => resolve({ error: e.message }));
    });
}

async function main() {
    console.log('=== AGREGANDO PERMISOS DE IVAN ===\n');
    
    // Usar sintaxis correcta para arrays de texto en PostgreSQL
    const apps = [
        { name: 'Cotizaciones', condition: "NOT ('Ivan' = ANY(permitted_users))" },
        { name: 'Ventas', condition: "NOT ('Ivan' = ANY(permitted_users))" },
        { name: 'Recepción Taller', condition: "NOT ('Ivan' = ANY(permitted_users))" },
        { name: 'Reparaciones', condition: "NOT ('Ivan' = ANY(permitted_users))" },
        { name: 'Asistencia', condition: "NOT ('Ivan' = ANY(permitted_users))" },
        { name: 'Resumen Cliente', condition: "NOT ('Ivan' = ANY(permitted_users))" },
        { name: 'Nexus Life Line', condition: "NOT ('Ivan' = ANY(permitted_users))" },
        { name: 'Tickets Soporte', condition: "NOT ('Ivan' = ANY(permitted_users))" },
        { name: 'Gastos', condition: "NOT ('Ivan' = ANY(permitted_users))" }
    ];
    
    for (const app of apps) {
        const q = `docker exec supabase-full-db-motor psql -U postgres -d postgres -c "UPDATE erp_apps SET permitted_users = permitted_users || ARRAY['Ivan'] WHERE name = '${app.name}' AND ${app.condition}"`;
        const r = await cmd(q);
        if (r.code === 0 && r.stdout && r.stdout.includes('UPDATE 1')) {
            console.log('✓ ' + app.name + ': AGREGADO');
        } else if (r.code === 0) {
            console.log('○ ' + app.name + ': Ya tenía permisos');
        } else {
            console.log('✗ ' + app.name + ': ' + (r.stderr || '').substring(0, 80));
        }
    }
    
    // Verificar permisos después
    console.log('\n=== VERIFICACIÓN FINAL ===');
    const v = await cmd('docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT name, permitted_users FROM erp_apps ORDER BY name"');
    console.log(v.stdout || v.raw || v.error);
}

main().catch(console.error);
