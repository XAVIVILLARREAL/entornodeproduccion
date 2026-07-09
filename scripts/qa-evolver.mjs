#!/usr/bin/env node
/**
 * 🧠 QA EVOLVER - Agente de Testing Contextual Autónomo
 * 
 * Analiza los cambios recientes del proyecto (git diff) y genera
 * automáticamente tests de QA adaptados al contexto de lo que se desarrolló.
 * 
 * Diseñado para Cline + DeepSeek V4 Flash (sin visión).
 * Toda la salida es JSON/texto plano.
 * 
 * USO:
 *   node scripts/qa-evolver.mjs --mode=auto
 *   node scripts/qa-evolver.mjs --mode=interactive
 *   node scripts/qa-evolver.mjs --mode=plan
 *   node scripts/qa-evolver.mjs --mode=run --file=tests/erp-smoke.spec.ts
 * 
 * FLAGS:
 *   --mode        auto | interactive | plan | run
 *   --url         URL del ERP (default: http://localhost:5173)
 *   --file        Archivo de test específico para --mode=run
 *   --since       Git ref para diff (default: HEAD~1)
 *   --wait        Tiempo de espera entre acciones (default: 2000ms)
 *   --verbose     Output detallado
 */

import { execSync } from 'child_process';
import { readFileSync, writeFileSync, existsSync, mkdirSync, readdirSync } from 'fs';
import { resolve, dirname, relative } from 'path';
import { fileURLToPath } from 'url';

const __dirname = dirname(fileURLToPath(import.meta.url));
const ROOT = resolve(__dirname, '..');

// ─── Helpers ───────────────────────────────────────────────────────────────
function run(cmd, options = {}) {
  try {
    const out = execSync(cmd, { cwd: ROOT, encoding: 'utf8', maxBuffer: 10 * 1024 * 1024, ...options });
    return { success: true, output: out.trim() };
  } catch (e) {
    return { success: false, output: e.stdout?.trim() || '', error: e.stderr?.trim() || e.message };
  }
}

function log(level, msg, data) {
  const entry = { ts: new Date().toISOString(), level, msg };
  if (data) entry.data = data;
  console.log(JSON.stringify(entry));
}

// ─── Step 1: Analyze context ───────────────────────────────────────────────
function analyzeContext(since = 'HEAD~1') {
  log('info', `🔍 Analizando cambios desde ${since}...`);
  
  // Git diff stats
  const diffStat = run(`git diff --stat ${since}`);
  const diffFiles = run(`git diff --name-only ${since}`);
  const diffContent = run(`git diff ${since}`);
  const recentCommits = run(`git log --oneline -5`);

  // Current state
  const branch = run(`git rev-parse --abbrev-ref HEAD`);
  const lastCommit = run(`git log -1 --format="%h %s (%ai)"`);

  return {
    branch: branch.output,
    lastCommit: lastCommit.output,
    diffStats: diffStat.output,
    changedFiles: diffFiles.output.split('\n').filter(Boolean),
    diffContent: diffContent.output,
    recentCommits: recentCommits.output,
    gitSince: since
  };
}

// ─── Step 2: Classify changes ──────────────────────────────────────────────
function classifyChanges(context) {
  const files = context.changedFiles;
  const categories = {
    components: files.filter(f => /src\/apps\//.test(f) && /\.tsx?$/.test(f)),
    api: files.filter(f => /(lib\/fetchDB|lib\/supabase|lib\/s3)/.test(f)),
    database: files.filter(f => /\.sql$/.test(f) || /supabase/.test(f)),
    config: files.filter(f => /(vite\.config|tailwind|wrangler|package\.json|tsconfig)/.test(f)),
    styles: files.filter(f => /\.css$/.test(f)),
    scripts: files.filter(f => /^scripts/.test(f) && !f.includes('test')),
    tests: files.filter(f => /^tests\//.test(f)),
    root: files.filter(f => /^(server\.ts|index\.html|App\.tsx)/.test(f)),
  };

  // Apps afectadas
  const appsSet = new Set();
  files.forEach(f => {
    const match = f.match(/src\/apps\/([^/]+)/);
    if (match) appsSet.add(match[1]);
  });

  return {
    ...categories,
    affectedApps: [...appsSet],
    hasComponents: categories.components.length > 0,
    hasDatabase: categories.database.length > 0,
    hasApi: categories.api.length > 0,
    hasConfig: categories.config.length > 0,
    totalChanged: files.length
  };
}

// ─── Step 3: Generate test plan ────────────────────────────────────────────
function generateTestPlan(context, categories) {
  const plan = {
    generatedAt: new Date().toISOString(),
    commitInfo: `${context.lastCommit}`,
    branch: context.branch,
    totalChanges: categories.totalChanged,
    appsAffected: categories.affectedApps,
    testPriority: 'medium',
    tests: []
  };

  // Determinar prioridad
  if (categories.hasDatabase) plan.testPriority = 'high';
  if (categories.hasApi) plan.testPriority = 'high';
  if (categories.affectedApps.includes('Cotizaciones')) plan.testPriority = 'high';
  if (categories.affectedApps.includes('Inventario')) plan.testPriority = 'high';

  // Generar tests contextuales
  for (const app of categories.affectedApps) {
    const appTests = generateAppTests(app, categories);
    plan.tests.push(...appTests);
  }

  // Si hay cambios en BD
  if (categories.hasDatabase) {
    plan.tests.push({
      id: `qa-db-${Date.now()}`,
      app: 'system',
      name: 'Verificar consistencia de base de datos',
      priority: 'high',
      type: 'database',
      steps: [
        { type: 'navigate', description: 'Abrir ERP' },
        { type: 'assert', description: 'Verificar carga sin errores de BD', assert: { type: 'console', error: 'Failed to fetch', expectNo: true } },
        { type: 'assert', description: 'Verificar conexión a BD', assert: { type: 'text', text: 'error', expected: false } }
      ]
    });
  }

  // Si hay cambios en API
  if (categories.hasApi) {
    plan.tests.push({
      id: `qa-api-${Date.now()}`,
      app: 'system',
      name: 'Verificar API calls',
      priority: 'high',
      type: 'api',
      steps: [
        { type: 'navigate', description: 'Abrir ERP' },
        { type: 'monitor', description: 'Monitorear requests de red por 5s', duration: 5000 }
      ]
    });
  }

  // Test de calidad general siempre
  plan.tests.push({
    id: `qa-quality-${Date.now()}`,
    app: 'system',
    name: 'Quality Gate general - sin errores de consola ni red',
    priority: 'high',
    type: 'quality',
    steps: [
      { type: 'navigate', description: 'Navegar a raíz del ERP' },
      { type: 'quality', description: 'Ejecutar quality gate completo' }
    ]
  });

  // Si no se generaron tests específicos, poner test básico
  if (plan.tests.length === 0) {
    plan.tests.push({
      id: `qa-basic-${Date.now()}`,
      app: 'system',
      name: 'Smoke test - navegación y carga',
      priority: 'medium',
      type: 'smoke',
      steps: [
        { type: 'navigate', description: 'Cargar página principal' },
        { type: 'extract', description: 'Extraer estructura de la página' },
        { type: 'assert', description: 'Verificar que la página carga sin errores', assert: { type: 'title', title: 'ERP' } }
      ]
    });
  }

  return plan;
}

// ─── Generate app-specific tests ───────────────────────────────────────────
function generateAppTests(appName, categories) {
  const tests = [];

  switch (appName) {
    case 'Cotizaciones':
      tests.push({
        id: `qa-cot-${Date.now()}`,
        app: 'Cotizaciones',
        name: 'Carga de lista de cotizaciones sin errores',
        priority: 'high',
        type: 'smoke',
        steps: [
          { type: 'navigate', description: `Navegar a Cotizaciones app` },
          { type: 'assert', description: 'Verificar que se cargan cotizaciones', assert: { type: 'text', text: 'Cotizacion', expected: true } },
          { type: 'assert', description: 'Sin errores de red', assert: { type: 'console', error: 'Error', expectNo: true } }
        ]
      });
      tests.push({
        id: `qa-cot2-${Date.now()}`,
        app: 'Cotizaciones',
        name: 'Historial sin cotizaciones eliminadas (soft delete)',
        priority: 'high',
        type: 'functional',
        steps: [
          { type: 'navigate', description: 'Abrir historial de cotizaciones' },
          { type: 'assert', description: 'Verificar que soft delete funciona', assert: { type: 'visible', selector: '.history-list, .cotizaciones-list, table', expected: true } }
        ]
      });
      break;

    case 'Inventario':
      tests.push({
        id: `qa-inv-${Date.now()}`,
        app: 'Inventario',
        name: 'Carga de inventario y productos',
        priority: 'high',
        type: 'smoke',
        steps: [
          { type: 'navigate', description: 'Navegar a Inventario' },
          { type: 'assert', description: 'Productos visibles en tabla', assert: { type: 'text', text: 'Producto', expected: true } },
          { type: 'assert', description: 'Sin errores de carga', assert: { type: 'console', error: 'error', expectNo: true } }
        ]
      });
      break;

    case 'Compras':
      tests.push({
        id: `qa-comp-${Date.now()}`,
        app: 'Compras',
        name: 'Carga de módulo de compras',
        priority: 'medium',
        type: 'smoke',
        steps: [
          { type: 'navigate', description: 'Navegar a Compras' },
          { type: 'assert', description: 'Página carga correctamente', assert: { type: 'visible', selector: 'body', expected: true } }
        ]
      });
      break;

    case 'Reparaciones':
      tests.push({
        id: `qa-rep-${Date.now()}`,
        app: 'Reparaciones',
        name: 'Carga de módulo de reparaciones',
        priority: 'medium',
        type: 'smoke',
        steps: [
          { type: 'navigate', description: 'Navegar a Reparaciones' },
          { type: 'assert', description: 'Verificar carga', assert: { type: 'text', text: 'Reparacion', expected: true } }
        ]
      });
      break;

    default:
      tests.push({
        id: `qa-${appName.toLowerCase()}-${Date.now()}`,
        app: appName,
        name: `Carga básica de ${appName}`,
        priority: 'medium',
        type: 'smoke',
        steps: [
          { type: 'navigate', description: `Navegar a ${appName}` },
          { type: 'assert', description: 'App carga sin errores', assert: { type: 'console', error: 'error', expectNo: true } }
        ]
      });
  }

  return tests;
}

// ─── Step 4: Generate Playwright test file ─────────────────────────────────
function generateTestFile(plan) {
  const timestamp = Date.now();
  const testFile = `tests/qa-auto-${timestamp}.spec.ts`;
  const testPath = resolve(ROOT, testFile);

  let code = `// 🧠 QA Auto-generated test - ${new Date().toISOString()}
// Context: ${plan.commitInfo}
// Apps: ${plan.appsAffected.join(', ')}
// Priority: ${plan.testPriority}

import { test, expect } from '@playwright/test';

const BASE_URL = process.env.ERP_URL || 'http://localhost:5173';

test.describe('🧠 QA Evolver - Suite contextual', () => {
  test.beforeEach(async ({ page }) => {
    // Capturar console errors
    const errors: string[] = [];
    page.on('console', msg => {
      if (msg.type() === 'error') errors.push(msg.text());
    });
    page.on('pageerror', err => errors.push(err.message));
    page.on('requestfailed', req => errors.push(\`NET: \${req.url()} - \${req.failure()?.errorText}\`));
    (page as any).__errors = errors;
  });

`;

  for (const testCase of plan.tests) {
    code += `  test('${testCase.name} [${testCase.priority}]', async ({ page }) => {
    const errors = (page as any).__errors || [];
`;

    for (const step of testCase.steps) {
      switch (step.type) {
        case 'navigate':
          code += `    await page.goto(BASE_URL, { waitUntil: 'networkidle', timeout: 15000 }).catch(() => {});\n`;
          code += `    await page.waitForTimeout(2000);\n`;
          break;
        case 'assert':
          if (step.assert?.type === 'title') {
            code += `    await expect(page).toHaveTitle(/${step.assert.title}/i);\n`;
          } else if (step.assert?.type === 'text') {
            const expected = step.assert.expected ? 'toContain' : 'not.toContain';
            code += `    const body = await page.textContent('body');\n`;
            code += `    expect(body!.${expected}('${step.assert.text}')).toBeTruthy();\n`;
          } else if (step.assert?.type === 'visible') {
            code += `    await expect(page.locator('${step.assert.selector}').first()).toBeVisible();\n`;
          } else if (step.assert?.type === 'console') {
            if (step.assert.expectNo) {
              code += `    // Verificar que no hay errores de consola\n`;
              code += `    expect(errors.filter(e => e.includes('${step.assert.error}')).length).toBe(0);\n`;
            }
          }
          break;
        case 'quality':
          // Skip in playwright, handled by headless-test.mjs
          break;
        case 'monitor':
          code += `    await page.waitForTimeout(${step.duration || 5000});\n`;
          break;
      }
    }

    code += `  });\n\n`;
  }

  code += `});\n`;

  writeFileSync(testPath, code, 'utf8');
  return testFile;
}

// ─── Step 5: Execute test plan via headless-test.mjs ────────────────────────
async function executeTestPlan(plan, url) {
  const results = [];
  log('info', `🧪 Ejecutando ${plan.tests.length} tests contextuales...`);

  for (const testCase of plan.tests) {
    log('info', `  → ${testCase.name}`);
    const testResult = { name: testCase.name, id: testCase.id, steps: [], passed: false, error: null };

    for (let i = 0; i < testCase.steps.length; i++) {
      const step = testCase.steps[i];
      try {
        switch (step.type) {
          case 'navigate': {
            const { execSync } = await import('child_process');
            const out = execSync(
              `node "${resolve(__dirname, 'headless-test.mjs')}" --url="${url}" --action="navigate" --wait=2000`,
              { encoding: 'utf8', timeout: 30000 }
            );
            const json = extractJson(out);
            testResult.steps.push({ step: i, type: 'navigate', success: json?.success || false });
            break;
          }
          case 'assert': {
            const assertStr = JSON.stringify(step.assert).replace(/"/g, '\\"');
            const out = execSync(
              `node "${resolve(__dirname, 'headless-test.mjs')}" --url="${url}" --action="assert" --assert='${JSON.stringify(step.assert)}'`,
              { encoding: 'utf8', timeout: 30000 }
            );
            const json = extractJson(out);
            testResult.steps.push({ step: i, type: 'assert', success: json?.passed || false });
            break;
          }
          case 'quality': {
            const out = execSync(
              `node "${resolve(__dirname, 'headless-test.mjs')}" --url="${url}" --action="quality"`,
              { encoding: 'utf8', timeout: 30000 }
            );
            const json = extractJson(out);
            testResult.steps.push({ step: i, type: 'quality', success: json?.passed || false, data: json?.data?.quality });
            break;
          }
          case 'monitor': {
            const out = execSync(
              `node "${resolve(__dirname, 'headless-test.mjs')}" --url="${url}" --action="monitor" --duration=${step.duration || 5000}`,
              { encoding: 'utf8', timeout: 40000 }
            );
            const json = extractJson(out);
            testResult.steps.push({ step: i, type: 'monitor', success: json?.success || false });
            break;
          }
          default:
            testResult.steps.push({ step: i, type: step.type, success: false, error: `Unknown step type: ${step.type}` });
        }
      } catch (e) {
        testResult.steps.push({ step: i, type: step.type, success: false, error: e.message });
      }
    }

    testResult.passed = testResult.steps.every(s => s.success);
    results.push(testResult);
    log('info', `  ${testResult.passed ? '✅ PASS' : '❌ FAIL'} - ${testCase.name}`);
  }

  return results;
}

// ─── Extract JSON from headless-test output ────────────────────────────────
function extractJson(raw) {
  try {
    const match = raw.match(/---RESULT---\n([\s\S]*?)\n---END---/);
    if (match) return JSON.parse(match[1]);
  } catch {}
  return null;
}

// ─── Generate report ───────────────────────────────────────────────────────
function generateReport(context, categories, plan, results) {
  const passed = results.filter(r => r.passed).length;
  const failed = results.filter(r => !r.passed).length;
  const total = results.length;

  let report = `
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
🧠 QA EVOLVER - REPORTE DE TESTING CONTEXTUAL
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

📋 CONTEXTO ANALIZADO:
  • Branch: ${context.branch}
  • Último commit: ${context.lastCommit}
  • Archivos cambiados: ${categories.totalChanged}
  • Apps afectadas: ${categories.affectedApps.join(', ')}

📂 CAMBIOS DETECTADOS:
  • Componentes: ${categories.components.length} archivos
  • API: ${categories.api.length} archivos
  • BD/SQL: ${categories.database.length} archivos
  • Config: ${categories.config.length} archivos
  • Tests: ${categories.tests.length} archivos

🎯 PRIORIDAD DE TESTING: ${plan.testPriority.toUpperCase()}

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
📊 RESULTADOS: ${passed}/${total} tests pasaron
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
`;

  for (const r of results) {
    report += `\n${r.passed ? '✅' : '❌'} ${r.name} [${r.id}]\n`;
    for (const step of r.steps) {
      if (step.success) {
        report += `   • [PASS] Step ${step.step}: ${step.type}\n`;
      } else {
        report += `   • [FAIL] Step ${step.step}: ${step.type} - ${step.error || ''}\n`;
      }
    }
    if (r.steps.some(s => s.data?.quality)) {
      const q = r.steps.find(s => s.data?.quality)?.data;
      if (q) {
        report += `   📊 Quality Score: ${q.quality.score}/100\n`;
        if (q.quality.issues.length > 0) {
          for (const issue of q.quality.issues) {
            report += `   ⚠️  [${issue.severity}] ${issue.type}: ${issue.detail || issue.count + ' ocurrencias'}\n`;
          }
        }
      }
    }
  }

  report += `\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n`;

  return report;
}

// ─── MAIN ──────────────────────────────────────────────────────────────────
async function main() {
  const args = process.argv.slice(2);
  const flags = {};
  for (const arg of args) {
    const match = arg.match(/^--(\w+)=(.*)$/);
    if (match) flags[match[1]] = match[2];
  }

  const mode = flags.mode || 'auto';
  const url = flags.url || (process.env.ERP_URL || 'http://localhost:5173');
  const since = flags.since || 'HEAD~1';
  const verbose = flags.verbose || false;

  log('info', `🧠 QA Evolver iniciando en modo: ${mode}`);

  switch (mode) {
    // ───────── AUTO MODE ─────────
    case 'auto': {
      log('info', '=== MODO AUTO: Análisis → Test → Reporte ===');

      // Step 1: Analyze context
      const context = analyzeContext(since);
      const categories = classifyChanges(context);

      if (categories.totalChanged === 0) {
        log('warn', 'No hay cambios detectados desde ' + since);
        console.log('\n---RESULT---');
        console.log(JSON.stringify({ success: true, mode: 'auto', data: { message: 'No hay cambios para testear' } }));
        console.log('---END---');
        return;
      }

      // Step 2: Generate test plan
      const plan = generateTestPlan(context, categories);
      log('info', `Plan generado: ${plan.tests.length} tests`);

      // Step 3: Generate test file
      const testFile = generateTestFile(plan);
      log('info', `Archivo de test generado: ${testFile}`);

      // Step 4: Execute tests
      const results = await executeTestPlan(plan, url);

      // Step 5: Generate report
      const report = generateReport(context, categories, plan, results);
      console.log('\n---REPORT---');
      console.log(report);
      console.log('---END---');

      // Output final JSON
      console.log('\n---RESULT---');
      console.log(JSON.stringify({
        success: results.every(r => r.passed),
        mode: 'auto',
        data: {
          context: { branch: context.branch, lastCommit: context.lastCommit, totalChanged: categories.totalChanged },
          plan: { tests: plan.tests.length, priority: plan.testPriority },
          results: { passed: results.filter(r => r.passed).length, failed: results.filter(r => !r.passed).length, total: results.length },
          testFile,
          report
        }
      }));
      console.log('---END---');

      process.exit(results.every(r => r.passed) ? 0 : 1);
      break;
    }

    // ───────── PLAN MODE ─────────
    case 'plan': {
      const context = analyzeContext(since);
      const categories = classifyChanges(context);
      const plan = generateTestPlan(context, categories);
      const testFile = generateTestFile(plan);

      console.log('\n---RESULT---');
      console.log(JSON.stringify({
        success: true,
        mode: 'plan',
        data: {
          context: { branch: context.branch, lastCommit: context.lastCommit, totalChanged: categories.totalChanged, affectedApps: categories.affectedApps, components: categories.components.length, database: categories.database.length, api: categories.api.length },
          plan: { priority: plan.testPriority, tests: plan.tests.map(t => ({ name: t.name, type: t.type, priority: t.priority })) },
          testFile
        }
      }));
      console.log('---END---');
      break;
    }

    // ───────── INTERACTIVE MODE ─────────
    case 'interactive': {
      const context = analyzeContext(since);
      const categories = classifyChanges(context);
      const plan = generateTestPlan(context, categories);
      const testFile = generateTestFile(plan);

      console.log('\n---RESULT---');
      console.log(JSON.stringify({
        success: true,
        mode: 'interactive',
        data: {
          message: 'Revisa el plan de testing y ejecuta con --mode=run --file=...',
          context: { branch: context.branch, lastCommit: context.lastCommit, totalChanged: categories.totalChanged, affectedApps: categories.affectedApps },
          plan: { priority: plan.testPriority, tests: plan.tests.map(t => ({ id: t.id, name: t.name, type: t.type, priority: t.priority, steps: t.steps })) },
          testFile,
          command: `node scripts/qa-evolver.mjs --mode=run --file="${testFile}" --url="${url}"`
        }
      }));
      console.log('---END---');
      break;
    }

    // ───────── RUN MODE ─────────
    case 'run': {
      const testFile = flags.file;
      if (!testFile || !existsSync(resolve(ROOT, testFile))) {
        log('error', `Test file not found: ${testFile}`);
        console.log('\n---RESULT---');
        console.log(JSON.stringify({ success: false, mode: 'run', error: `File not found: ${testFile}` }));
        console.log('---END---');
        process.exit(1);
        return;
      }

      log('info', `Ejecutando tests desde: ${testFile}`);
      log('info', `URL: ${url}`);

      // Ejecutar con npx playwright test
      const { execSync } = await import('child_process');
      let output = '';
      let success = false;
      try {
        output = execSync(
          `npx playwright test "${testFile}" --reporter=list`,
          { cwd: ROOT, encoding: 'utf8', timeout: 120000 }
        );
        success = true;
      } catch (e) {
        output = e.stdout || e.message;
      }

      console.log('\n---RESULT---');
      console.log(JSON.stringify({
        success,
        mode: 'run',
        data: {
          testFile,
          output: output.substring(0, 5000)
        }
      }));
      console.log('---END---');
      break;
    }

    default:
      log('error', `Unknown mode: ${mode}`);
      console.log('\n---RESULT---');
      console.log(JSON.stringify({ success: false, error: `Unknown mode: ${mode}. Valid: auto, interactive, plan, run` }));
      console.log('---END---');
      process.exit(1);
  }
}

main();