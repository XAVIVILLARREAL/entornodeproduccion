const https = require('https');
const API = 'xtreme-god-v3-8f2d9a1b4c';

function cmd(c) {
  return new Promise(r => {
    const u = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + encodeURIComponent(c);
    https.get(u, {headers:{'X-API-Key':API}}, res => {
      let d='';
      res.on('data',x=>d+=x);
      res.on('end',() => { 
        try{r(JSON.parse(d))}catch(e){r({raw:d})}
      });
    });
  });
}

(async()=>{
  console.log('=== Verificando tabla reparaciones ===');
  
  // Verificar si existe la tabla
  const check = await cmd(`docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT table_name FROM information_schema.tables WHERE table_schema='public' AND table_name='reparaciones'"`);
  console.log('Tabla reparaciones:', check.stdout || check.raw || JSON.stringify(check));
  
  // Si no existe, crearla
  if (!check.stdout?.includes('reparaciones')) {
    console.log('Creando tabla reparaciones...');
    const create = await cmd(`docker exec supabase-full-db-motor psql -U postgres -d postgres -c "
CREATE TABLE IF NOT EXISTS reparaciones (
  id SERIAL PRIMARY KEY,
  cliente_id INTEGER,
  fecha_ingreso TIMESTAMPTZ DEFAULT NOW(),
  fecha_salida TIMESTAMPTZ,
  estado VARCHAR(50) DEFAULT 'abierta',
  descripcion TEXT,
  dispositivo VARCHAR(255),
  notas TEXT,
  tecnico VARCHAR(100),
  costo DECIMAL(10,2),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_reparaciones_cliente_id ON reparaciones(cliente_id);
CREATE INDEX IF NOT EXISTS idx_reparaciones_estado ON reparaciones(estado);
ALTER TABLE reparaciones ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS 'reparaciones_all' ON reparaciones;
CREATE POLICY 'reparaciones_all' ON reparaciones FOR ALL USING (true) WITH CHECK (true);
"`);
    console.log('CREATE result:', create.stdout || create.raw || JSON.stringify(create));
  }
  
  // Verificar estructura
  const desc = await cmd(`docker exec supabase-full-db-motor psql -U postgres -d postgres -c "\\d reparaciones"`);
  console.log('Estructura reparaciones:', desc.stdout || desc.raw || JSON.stringify(desc));
  
  console.log('=== Verificación completa ===');
})();
