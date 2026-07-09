#!/usr/bin/env node
/**
 * scripts/sign-anon-jwt.mjs
 *
 * Genera un JWT anon firmado con el PGRST_JWT_SECRET usado por el container
 * de PostgREST. Se usa para mantener sincronizado el SUPABASE_KEY del erp-app
 * con el secret del postgrest.
 *
 * Uso:
 *   node scripts/sign-anon-jwt.mjs                        # usa PGRST_JWT_SECRET del .env
 *   node scripts/sign-anon-jwt.mjs --secret "mi-secret"  # usa el secret pasado como flag
 *
 * Output: el JWT en stdout. Copia el valor al docker-compose.yml (erp-app
 * environment: SUPABASE_KEY) cuando rotes el secret.
 */
import crypto from 'node:crypto';

const args = process.argv.slice(2);
let secret = process.env.PGRST_JWT_SECRET;
for (let i = 0; i < args.length; i++) {
  if (args[i] === '--secret' && args[i + 1]) {
    secret = args[i + 1];
    i++;
  } else if (args[i] === '--help' || args[i] === '-h') {
    console.log('Uso: node scripts/sign-anon-jwt.mjs [--secret <secret>]');
    process.exit(0);
  }
}

if (!secret || secret.length < 32) {
  console.error('Error: PGRST_JWT_SECRET debe tener al menos 32 caracteres.');
  console.error('  - Pasa --secret "mi-secret" como flag');
  console.error('  - O export PGRST_JWT_SECRET=mi-secret antes de correr este script');
  process.exit(1);
}

const header = Buffer.from(JSON.stringify({ alg: 'HS256', typ: 'JWT' })).toString('base64url');
const payload = Buffer.from(JSON.stringify({ role: 'anon' })).toString('base64url');
const data = `${header}.${payload}`;
const sig = crypto.createHmac('sha256', secret).update(data).digest('base64url');
const jwt = `${data}.${sig}`;

console.log(jwt);
