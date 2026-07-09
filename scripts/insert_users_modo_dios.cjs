const https = require('https');
const MCP_URL = 'https://mcp-server.xtremediagnostics.com';
const API_KEY = 'xtreme-god-v3-8f2d9a1b4c';

function execCmd(command) {
    return new Promise((resolve) => {
        const url = MCP_URL + '/shell/exec?cmd=' + encodeURIComponent(command);
        const req = https.get(url, { headers: { 'X-API-Key': API_KEY } }, (res) => {
            let data = '';
            res.on('data', chunk => data += chunk);
            res.on('end', () => {
                try {
                    resolve(JSON.parse(data));
                } catch (e) {
                    resolve({ raw: data });
                }
            });
        });
        req.on('error', e => resolve({ error: e.message }));
    });
}

async function main() {
    // Primero verificar que podemos acceder a la BD
    console.log('1. Verificando conexión a supabase-full-db-motor...');
    const test = await execCmd('docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT 1"');
    console.log('   Test:', test.code === 0 ? 'OK' : 'ERROR');
    
    // Insertar usuarios usando valores escapados correctamente
    console.log('\n2. Insertando usuarios...');
    
    const users = [
        { name: 'Valeria', pass: 'departamentocomercial' },
        { name: 'Ivan', pass: 'Ingenieria1234' },
        { name: 'Laura', pass: 'Amor' },
        { name: 'Javier', pass: 'envios' },
        { name: 'Jona', pass: 'Sistemas1234' }
    ];
    
    for (const user of users) {
        // Usar $1, $2 para parámetros (PostgreSQL prepared statements no disponibles en línea)
        // Pero podemos usar E'' para escapar unicode
        const escapedName = Buffer.from(user.name).toString('hex');
        const escapedPass = Buffer.from(user.pass).toString('hex');
        
        // Construir query con conversión hex -> bytes
        let insertQuery = `docker exec supabase-full-db-motor psql -U postgres -d postgres -c "INSERT INTO erp_users (username, password_hash, role, session_time, status) SELECT decode('${escapedName}', 'hex'), decode('${escapedPass}', 'hex'), 'user', 'Semanal', 'active' WHERE NOT EXISTS (SELECT 1 FROM erp_users WHERE username = decode('${escapedName}', 'hex'))"`;
        
        const result = await execCmd(insertQuery);
        if (result.code === 0) {
            console.log('   ' + user.name + ': OK');
        } else {
            console.log('   ' + user.name + ': ' + (result.stderr || 'Error'));
        }
        
        // Update si existe
        let updateQuery = `docker exec supabase-full-db-motor psql -U postgres -d postgres -c "UPDATE erp_users SET password_hash = decode('${escapedPass}', 'hex'), role = 'user', session_time = 'Semanal' WHERE username = decode('${escapedName}', 'hex')"`;
        await execCmd(updateQuery);
    }
    
    // Verificar resultado
    console.log('\n3. Verificando usuarios...');
    const verify = await execCmd('docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT username, role FROM erp_users ORDER BY username"');
    console.log('   Resultado:', verify.stdout || verify.raw);
}

main().catch(console.error);
