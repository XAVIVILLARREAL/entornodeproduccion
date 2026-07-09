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
  console.log('=== Creando tabla reparaciones ===');
  
  // Crear tabla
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
)"`);
  console.log('CREATE TABLE:', create.code === 0 ? 'OK' : create.stderr || create.raw);
  
  // Crear índices
  const idx1 = await cmd(`docker exec supabase-full-db-motor psql -U postgres -d postgres -c "CREATE INDEX IF NOT EXISTS idx_reparaciones_cliente_id ON reparaciones(cliente_id)"`);
  console.log('INDEX cliente_id:', idx1.code === 0 ? 'OK' : idx1.stderr);
  
  const idx2 = await cmd(`docker exec supabase-full-db-motor psql -U postgres -d postgres -c "CREATE INDEX IF NOT EXISTS idx_reparaciones_estado ON reparaciones(estado)"`);
  console.log('INDEX estado:', idx2.code === 0 ? 'OK' : idx2.stderr);
  
  // Habilitar RLS
  const rls = await cmd(`docker exec supabase-full-db-motor psql -U postgres -d postgres -c "ALTER TABLE reparaciones ENABLE ROW LEVEL SECURITY"`);
  console.log('RLS:', rls.code === 0 ? 'OK' : rls.stderr);
  
  // Crear política con comillas dobles escapadas
  const policy = await cmd(`docker exec supabase-full-db-motor psql -U postgres -d postgres -c "CREATE POLICY reparaciones_all ON reparaciones FOR ALL USING (true) WITH CHECK (true)"`);
  console.log('POLICY:', policy.code === 0 ? 'OK' : policy.stderr || policy.raw);
  
  // Verificar
  const desc = await cmd(`docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT column_name, data_type FROM information_schema.columns WHERE table_name='reparaciones' ORDER BY ordinal_position"`);
  console.log('Columnas:', desc.stdout || desc.raw);
  
  console.log('=== Tabla reparaciones creada ===');
})();
