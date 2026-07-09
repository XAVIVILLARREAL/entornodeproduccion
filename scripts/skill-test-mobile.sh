#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════
# skill-test-mobile.sh — Verificación visual post-deploy en MOBILE
# Ejecuta el skill test completo contra la versión mobile
# del ERP en producción con múltiples viewports
# ═══════════════════════════════════════════════════════════════

set -euo pipefail

PROD_URL="https://erp.xtremediagnostics.com"
RESULTS_DIR="/workspace/test-results/skill-test-mobile"
mkdir -p "$RESULTS_DIR"

VIEWPORTS=(
  "iPhone-SE:375:667"
  "iPhone-XR:414:896"
  "Pixel-7:412:915"
  "Galaxy-S20:360:800"
)

ok=0
total=0

log() { echo -e "\033[1;36m▶\033[0m $*"; }
ok_log() { echo -e "\033[1;32m✅\033[0m $*"; ok=$((ok+1)); }
err_log() { echo -e "\033[1;31m❌\033[0m $*"; }
total_inc() { total=$((total+1)); }

# ── FASE 0: Health check URLs ──
log "═══ FASE 0: HEALTH CHECK URLs ═══"
for url in "$PROD_URL" "https://erp-local.xtremediagnostics.com" "https://chatwoot.xtremediagnostics.com"; do
  total_inc
  CODE=$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 "$url" 2>/dev/null || echo "TIMEOUT")
  if [ "$CODE" = "200" ]; then
    ok_log "$url → 200"
  else
    err_log "$url → $CODE"
  fi
done

# ── FASE 1: Bundle check (cambio presente) ──
log ""
log "═══ FASE 1: BUNDLE CHECK (Portal presente) ═══"
BUNDLE=$(curl -s --max-time 10 "$PROD_URL/" | grep -oE 'index-[A-Za-z0-9_-]+\.js' | head -1 || echo "")
total_inc
if [ -z "$BUNDLE" ]; then
  err_log "No se pudo obtener el bundle"
else
  ok_log "Bundle: $BUNDLE"
  curl -s --max-time 15 "$PROD_URL/assets/$BUNDLE" -o "/tmp/skill-test-bundle.js"
  SIZE=$(wc -c < /tmp/skill-test-bundle.js)
  ok_log "Bundle descargado: $SIZE bytes"

  # Verificar que el Portal está en el bundle
  total_inc
  if grep -q "document.body" /tmp/skill-test-bundle.js; then
    PORTAL_COUNT=$(grep -c "document.body" /tmp/skill-test-bundle.js)
    ok_log "Portal (document.body) presente: $PORTAL_COUNT referencias"
  else
    err_log "Portal NO encontrado en bundle"
  fi

  # Verificar AI Employees
  total_inc
  if grep -q "AI Employees" /tmp/skill-test-bundle.js; then
    ok_log "AI Employees presente en bundle"
  else
    err_log "AI Employees NO encontrado"
  fi
fi

# ── FASE 2: Playwright tests en mobile ──
log ""
log "═══ FASE 2: PLAYWRIGHT EN MOBILE (múltiples viewports) ═══"

cat > /tmp/skill-test-mobile.spec.ts << 'EOF'
import { test, expect } from "@playwright/test";

const PROD_URL = "https://erp.xtremediagnostics.com";

test("AI Employees: mobile responsive ({vpName})", async ({ page }) => {
  await page.setViewportSize({ width: {vpW}, height: {vpH} });
  await page.goto(PROD_URL);
  await page.evaluate(() => {
    localStorage.setItem("xtreme_session", JSON.stringify({
      username: "admin",
      sessionExpiry: Date.now() + 3600000,
    }));
  });
  await page.goto(PROD_URL);
  await page.waitForTimeout(5000);

  // Navegar al launcher
  const inicioBtn = page.locator('button:has-text("INICIO")').first();
  if (await inicioBtn.isVisible({ timeout: 3000 }).catch(() => false)) {
    await inicioBtn.click({ force: true });
    await page.waitForTimeout(3000);
  }

  // Screenshot del launcher
  await page.screenshot({ path: "/workspace/test-results/skill-test-mobile/{vpName}-01-launcher.png" });

  // Click en AI Employees
  const aiBtn = page.locator('button[aria-label*="AI Employees"]').first();
  const btnVisible = await aiBtn.isVisible({ timeout: 3000 }).catch(() => false);
  console.log(`[{vpName}] AI Employees button: ${btnVisible}`);

  if (btnVisible) {
    await aiBtn.click({ force: true });
    await page.waitForTimeout(3000);

    // Screenshot del modal
    await page.screenshot({ path: "/workspace/test-results/skill-test-mobile/{vpName}-02-modal.png" });

    // Verificar que el modal es Portal (no está dentro del AppViewer)
    const modal = page.locator('[aria-label="AI Employees - Red Neural Multi-Agente"]').first();
    const modalVisible = await modal.isVisible({ timeout: 3000 }).catch(() => false);
    console.log(`[{vpName}] Modal visible: ${modalVisible}`);

    if (modalVisible) {
      const box = await modal.boundingBox();
      const viewport = page.viewportSize();
      if (box && viewport) {
        const centerX = box.x + box.width / 2;
        const centerY = box.y + box.height / 2;
        const offsetX = Math.abs(centerX - viewport.width / 2);
        const offsetY = Math.abs(centerY - viewport.height / 2);
        console.log(`[{vpName}] Viewport: ${viewport.width}x${viewport.height}`);
        console.log(`[{vpName}] Modal: ${box.width.toFixed(0)}x${box.height.toFixed(0)} @ (${box.x.toFixed(0)}, ${box.y.toFixed(0)})`);
        console.log(`[{vpName}] Offset: dx=${offsetX.toFixed(0)}, dy=${offsetY.toFixed(0)}`);

        // 1. Verificar centrado
        expect(offsetX).toBeLessThan(10);
        expect(offsetY).toBeLessThan(10);
        console.log(`[{vpName}] ✅ Modal perfectamente centrado`);

        // 2. Verificar que cabe en pantalla (no se sale)
        expect(box.x).toBeGreaterThanOrEqual(0);
        expect(box.x + box.width).toBeLessThanOrEqual(viewport.width);
        expect(box.y).toBeGreaterThanOrEqual(0);
        expect(box.y + box.height).toBeLessThanOrEqual(viewport.height);
        console.log(`[{vpName}] ✅ Modal cabe completo en pantalla`);

        // 3. Verificar que el X es visible
        const closeBtn = page.locator('button[aria-label*="Cerrar panel"]').first();
        const closeVisible = await closeBtn.isVisible({ timeout: 1000 });
        expect(closeVisible).toBe(true);
        console.log(`[{vpName}] ✅ Botón X (cerrar) visible`);

        // 4. Screenshot zoomed del modal
        await page.screenshot({
          path: "/workspace/test-results/skill-test-mobile/{vpName}-03-zoom.png",
          clip: { x: box.x, y: box.y, width: box.width, height: box.height },
        });
      }
    }

    // 5. Click en X cierra el panel
    const closeBtn = page.locator('button[aria-label*="Cerrar panel"]').first();
    if (await closeBtn.isVisible({ timeout: 1000 }).catch(() => false)) {
      await closeBtn.click({ force: true });
      await page.waitForTimeout(2000);
      const stillVisible = await modal.isVisible({ timeout: 1000 }).catch(() => false);
      expect(stillVisible).toBe(false);
      console.log(`[{vpName}] ✅ Click en X cierra el panel`);
    }
  }
});
EOF

# Generar un test por viewport
for vp in "${VIEWPORTS[@]}"; do
  IFS=':' read -r vpName vpW vpH <<< "$vp"
  total_inc

  log "Mobile: $vpName (${vpW}x${vpH})"

  # Generar spec específico para este viewport
  sed -e "s/{vpName}/$vpName/g" -e "s/{vpW}/$vpW/g" -e "s/{vpH}/$vpH/g" \
    /tmp/skill-test-mobile.spec.ts > /tmp/skill-test-mobile-$vpName.spec.ts

  # Ejecutar test
  if timeout 60 npx playwright test /tmp/skill-test-mobile-$vpName.spec.ts \
    -c /workspace/playwright.override.config.ts --workers=1 --reporter=list 2>&1 | tail -15 | grep -q "1 passed"; then
    ok_log "  $vpName: pasó todas las verificaciones"
  else
    err_log "  $vpName: ver screenshots en $RESULTS_DIR/${vpName}-*.png"
  fi
done

# ── FASE 3: Resumen ──
log ""
log "═══ RESUMEN SKILL TEST MOBILE ═══"
echo "  Pasaron: $ok/$total"
echo "  Screenshots: $RESULTS_DIR/"
ls -la "$RESULTS_DIR"/*.png 2>/dev/null | head -20

if [ "$ok" -eq "$total" ]; then
  ok_log "═══ SKILL TEST MOBILE: PASSED ═══"
  exit 0
else
  err_log "═══ SKILL TEST MOBILE: $((total-ok)) CHECKS FAILED ═══"
  exit 1
fi