#!/usr/bin/env node
/**
 * 🎯 CHROME DEVTOOLS (CDP) HEADLESS TEST ENGINE - ERP Xtreme Diagnostics
 * 
 * Sistema headless para testing automático, depuración y chequeo vía Chrome DevTools Protocol (CDP).
 * Diseñado para funcionar con modelos NO-visión (DeepSeek, GPT, etc.)
 * Toda la salida es JSON estructurado en texto plano.
 * 
 * USO:
 *   node scripts/headless-test.mjs --url="http://localhost:5010" --action="navigate"
 *   node scripts/headless-test.mjs --url="https://erp-local.xtremediagnostics.com" --action="extract" --selector=".app-grid"
 *   node scripts/headless-test.mjs --url="https://..." --action="interact" --steps='[{"type":"click","selector":".btn"}]'
 *   node scripts/headless-test.mjs --url="https://..." --action="assert" --assert='{"selector":".dashboard","visible":true}'
 *   node scripts/headless-test.mjs --url="https://..." --action="quality" --quality="true"
 */

import { chromium } from 'playwright';
import { readFileSync, existsSync } from 'fs';
import { resolve, dirname } from 'path';
import { fileURLToPath } from 'url';

const __dirname = dirname(fileURLToPath(import.meta.url));

// ─── Parse args ───────────────────────────────────────────────────────────
function parseArgs() {
  const args = process.argv.slice(2);
  const flags = {};
  for (const arg of args) {
    const match = arg.match(/^--(\w+)=(.*)$/);
    if (match) {
      let val = match[2];
      // Intentar parsear JSON
      try { val = JSON.parse(val); } catch {}
      flags[match[1]] = val;
    }
  }
  return flags;
}

// ─── Logging helper ────────────────────────────────────────────────────────
function log(level, msg, data) {
  const entry = { ts: new Date().toISOString(), level, msg };
  if (data) entry.data = data;
  console.log(JSON.stringify(entry));
}

// ─── Navigate & extract page info ──────────────────────────────────────────
async function navigate(page, url, waitMs = 3000) {
  log('info', `Navegando a ${url}`);
  await page.goto(url, { waitUntil: 'networkidle', timeout: 20000 }).catch(() =>
    page.goto(url, { timeout: 20000 }).catch(e => log('warn', `Navigation warning: ${e.message}`))
  );
  await page.waitForTimeout(waitMs);
  return await extractPage(page);
}

// ─── Extract full page info as text/JSON ──────────────────────────────────
async function extractPage(page) {
  const result = await page.evaluate(() => {
    // Console logs
    const logs = window.__playwright_logs || [];

    return {
      url: window.location.href,
      title: document.title,
      htmlLength: document.documentElement.outerHTML.length,
      textContent: document.body?.innerText?.substring(0, 5000) || '',
      // Estructura semántica
      headings: Array.from(document.querySelectorAll('h1,h2,h3,h4,h5,h6')).map(h => ({
        level: h.tagName,
        text: h.textContent.trim()
      })),
      links: Array.from(document.querySelectorAll('a[href]')).map(a => ({
        text: a.textContent.trim().substring(0, 60),
        href: a.getAttribute('href')
      })).filter(l => l.text).slice(0, 50),
      buttons: Array.from(document.querySelectorAll('button')).map(b => ({
        text: b.textContent.trim().substring(0, 60),
        visible: b.offsetParent !== null
      })).slice(0, 50),
      inputs: Array.from(document.querySelectorAll('input, select, textarea')).map(i => ({
        type: i.tagName,
        name: i.name || i.id || '',
        placeholder: i.placeholder || '',
        value: i.value?.substring(0, 100) || ''
      })).slice(0, 50),
      images: Array.from(document.querySelectorAll('img')).map(img => ({
        src: img.src,
        alt: img.alt,
        loaded: img.complete && img.naturalWidth > 0
      })).slice(0, 30),
      // Métricas de rendimiento
      performance: {
        loadTime: performance.timing ? performance.timing.loadEventEnd - performance.timing.navigationStart : 0,
        domNodes: document.querySelectorAll('*').length
      },
      // Errores conocidos
      errors: window.__playwright_errors || []
    };
  });

  return result;
}

// ─── Interact with page: clicks, type, wait, scroll ──────────────────────
async function interact(page, steps) {
  const results = [];
  for (let i = 0; i < steps.length; i++) {
    const step = steps[i];
    try {
      switch (step.type) {
        case 'click':
          if (step.selector) {
            await page.waitForSelector(step.selector, { timeout: 5000 });
            await page.click(step.selector);
          } else if (step.coords) {
            await page.mouse.click(step.coords.x, step.coords.y);
          } else if (step.text) {
            await page.getByText(step.text, { exact: !!step.exact }).click();
          }
          results.push({ step: i, type: 'click', success: true });
          break;

        case 'type':
          if (step.selector) {
            await page.waitForSelector(step.selector, { timeout: 5000 });
            await page.fill(step.selector, step.value || '');
          }
          results.push({ step: i, type: 'type', success: true });
          break;

        case 'wait':
          await page.waitForTimeout(step.ms || 2000);
          results.push({ step: i, type: 'wait', success: true });
          break;

        case 'scroll':
          await page.evaluate((y) => window.scrollTo(0, y || 0), step.y || 500);
          results.push({ step: i, type: 'scroll', success: true });
          break;

        case 'select':
          if (step.selector && step.value) {
            await page.waitForSelector(step.selector, { timeout: 5000 });
            await page.selectOption(step.selector, step.value);
          }
          results.push({ step: i, type: 'select', success: true });
          break;

        case 'evaluate':
          const jsResult = await page.evaluate(step.fn || (() => {}));
          results.push({ step: i, type: 'evaluate', success: true, result: jsResult });
          break;

        default:
          results.push({ step: i, type: step.type, success: false, error: `Unknown action type: ${step.type}` });
      }
    } catch (e) {
      results.push({ step: i, type: step.type, success: false, error: e.message });
    }
  }
  return results;
}

// ─── Assertions engine ─────────────────────────────────────────────────────
async function runAssertions(page, assertions) {
  const results = [];
  for (const assert of assertions) {
    try {
      switch (assert.type) {
        case 'visible': {
          const el = await page.$(assert.selector);
          const visible = el ? await el.isVisible() : false;
          results.push({ type: 'visible', selector: assert.selector, passed: visible === assert.expected, actual: visible });
          break;
        }
        case 'text': {
          const body = await page.evaluate(() => document.body.innerText);
          const has = body.includes(assert.text);
          results.push({ type: 'text', text: assert.text, passed: has === assert.expected, actual: has });
          break;
        }
        case 'count': {
          const count = await page.locator(assert.selector).count();
          results.push({ type: 'count', selector: assert.selector, passed: count === assert.expected, actual: count });
          break;
        }
        case 'url': {
          const url = page.url();
          const match = assert.pattern ? url.match(new RegExp(assert.pattern)) : url.includes(assert.url);
          results.push({ type: 'url', pattern: assert.pattern || assert.url, passed: !!match, actual: url });
          break;
        }
        case 'title': {
          const title = await page.title();
          results.push({ type: 'title', expected: assert.title, passed: title.includes(assert.title), actual: title });
          break;
        }
        case 'console': {
          // Check captured console errors
          const errors = await page.evaluate(() => window.__playwright_errors || []);
          const hasError = errors.some(e => e.includes(assert.error));
          results.push({ type: 'console', error: assert.error, passed: hasError !== !!assert.expectNo, actual: errors.length });
          break;
        }
        default:
          results.push({ type: assert.type, passed: false, error: `Unknown assertion: ${assert.type}` });
      }
    } catch (e) {
      results.push({ type: assert.type, passed: false, error: e.message });
    }
  }
  return results;
}

// ─── Quality gate: check console, network, DOM ─────────────────────────────
async function qualityGate(page) {
  const consoleErrors = await page.evaluate(() => window.__playwright_errors || []);
  const networkErrors = await page.evaluate(() => window.__playwright_network_errors || []);
  const pageInfo = await extractPage(page);

  const issues = [];
  if (consoleErrors.length > 0) issues.push({ severity: 'error', type: 'console', count: consoleErrors.length, samples: consoleErrors.slice(0, 5) });
  if (networkErrors.length > 0) issues.push({ severity: 'error', type: 'network', count: networkErrors.length, samples: networkErrors.slice(0, 5) });
  if (!pageInfo.title) issues.push({ severity: 'warning', type: 'title', detail: 'Página sin título' });
  if (pageInfo.performance.domNodes > 3000) issues.push({ severity: 'warning', type: 'dom', detail: `DOM muy grande: ${pageInfo.performance.domNodes} nodos` });
  if (pageInfo.images.length > 0) {
    const broken = pageInfo.images.filter(i => !i.loaded);
    if (broken.length > 0) issues.push({ severity: 'warning', type: 'images', count: broken.length, samples: broken.slice(0, 3).map(i => i.src) });
  }

  return {
    passed: issues.filter(i => i.severity === 'error').length === 0,
    score: Math.round(Math.max(0, 100 - (issues.length * 15))),
    issues,
    pageInfo: {
      title: pageInfo.title,
      url: pageInfo.url,
      domNodes: pageInfo.performance.domNodes,
      headings: pageInfo.headings.length,
      links: pageInfo.links.length,
      buttons: pageInfo.buttons.length,
      inputs: pageInfo.inputs.length,
      images: pageInfo.images.length
    }
  };
}

// ─── Setup console/error listeners on page ─────────────────────────────────
async function setupListeners(page) {
  await page.evaluate(() => {
    window.__playwright_logs = [];
    window.__playwright_errors = [];
    window.__playwright_network_errors = [];
  });

  page.on('console', msg => {
    const text = msg.text();
    if (msg.type() === 'error') {
      page.evaluate((t) => window.__playwright_errors.push(t), text).catch(() => {});
    }
    page.evaluate((t) => window.__playwright_logs.push({ type: msg.type(), text: t }), text).catch(() => {});
  });

  page.on('pageerror', err => {
    page.evaluate((e) => window.__playwright_errors.push(e), err.message).catch(() => {});
  });

  page.on('requestfailed', request => {
    const url = request.url();
    const error = request.failure()?.errorText || 'unknown';
    page.evaluate(([u, e]) => window.__playwright_network_errors.push(`${u}: ${e}`), [url, error]).catch(() => {});
  });
}

// ─── MAIN ──────────────────────────────────────────────────────────────────
async function main() {
  const flags = parseArgs();
  const url = flags.url || 'http://localhost:5173';
  const action = flags.action || 'navigate';
  const headless = flags.headless !== false;
  const verbose = flags.verbose || false;

  // Browser config
  const browserOptions = {
    headless,
    args: [
      '--no-sandbox',
      '--disable-setuid-sandbox',
      '--disable-dev-shm-usage',
      '--disable-gpu',
      '--window-size=1280,720'
    ]
  };

  // Usar Chrome system si está disponible
  const chromePath = process.env.PLAYWRIGHT_CHROME_PATH;
  if (chromePath) browserOptions.executablePath = chromePath;

  let browser;
  let result = { success: false, action, error: null, data: null };

  try {
    browser = await chromium.launch(browserOptions);
    const context = await browser.newContext({
      viewport: { width: 1280, height: 720 },
      userAgent: 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
    });
    const page = await context.newPage();
    await setupListeners(page);

    log('info', `Action: ${action} | URL: ${url} | Headless: ${headless}`);

    switch (action) {
      case 'navigate': {
        const pageInfo = await navigate(page, url);
        result = { success: true, action, data: { page: pageInfo } };
        break;
      }

      case 'extract': {
        await navigate(page, url, flags.wait || 2000);
        const pageInfo = await extractPage(page);
        // Si hay selector específico
        if (flags.selector) {
          const elements = await page.locator(flags.selector).all();
          const items = await Promise.all(elements.map(async (el, idx) => ({
            index: idx,
            text: await el.textContent().catch(() => ''),
            html: await el.innerHTML().catch(() => '').then(h => h.substring(0, 500)),
            visible: await el.isVisible().catch(() => false)
          })));
          pageInfo.extractedElements = items;
        }
        result = { success: true, action, data: { page: pageInfo } };
        break;
      }

      case 'interact': {
        const steps = flags.steps || [];
        await navigate(page, url, flags.wait || 1000);
        const interactionResults = await interact(page, steps);
        const pageAfter = await extractPage(page);
        result = { success: true, action, data: { interactionResults, pageAfter } };
        break;
      }

      case 'assert': {
        const assertions = flags.assert ? (Array.isArray(flags.assert) ? flags.assert : [flags.assert]) : [];
        await navigate(page, url, flags.wait || 2000);
        const assertResults = await runAssertions(page, assertions);
        const allPassed = assertResults.every(a => a.passed);
        result = { success: allPassed, action, passed: allPassed, data: { assertions: assertResults, page: await extractPage(page) } };
        break;
      }

      case 'quality': {
        await navigate(page, url, flags.wait || 3000);
        const quality = await qualityGate(page);
        result = { success: quality.passed, action, passed: quality.passed, data: { quality } };
        break;
      }

      case 'monitor': {
        // Navega y monitorea por N segundos capturando eventos
        const duration = flags.duration || 5000;
        await navigate(page, url, 1000);
        log('info', `Monitoreando por ${duration}ms...`);
        await page.waitForTimeout(duration);
        const pageInfo = await extractPage(page);
        const consoleLogs = await page.evaluate(() => window.__playwright_logs || []);
        const errors = await page.evaluate(() => window.__playwright_errors || []);
        const networkErrors = await page.evaluate(() => window.__playwright_network_errors || []);
        result = { success: true, action, data: { page: pageInfo, consoleLogs, errors, networkErrors } };
        break;
      }

      case 'screenshot': {
        await navigate(page, url, flags.wait || 2000);
        const screenshotPath = flags.output || `screenshot-${Date.now()}.png`;
        await page.screenshot({ path: screenshotPath, fullPage: flags.fullpage === true });
        result = { success: true, action, data: { screenshotPath, page: await extractPage(page) } };
        break;
      }

      default:
        result = { success: false, action, error: `Unknown action: ${action}. Valid: navigate, extract, interact, assert, quality, monitor, screenshot` };
    }

    await context.close();
  } catch (e) {
    log('error', `Fatal error: ${e.message}`);
    result = { success: false, action, error: e.message };
  } finally {
    if (browser) await browser.close().catch(() => {});
  }

  // Output final: JSON puro para que el agente lo lea
  const output = JSON.stringify(result, null, verbose ? 2 : 0);
  console.log('\n---RESULT---');
  console.log(output);
  console.log('---END---');

  // Exit code: 0 si todo ok, 1 si falló
  process.exit(result.success ? 0 : 1);
}

main();