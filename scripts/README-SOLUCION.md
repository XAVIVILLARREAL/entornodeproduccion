# 🔧 Diagnóstico: ¿Por qué Cline y Gemini se cuelgan?

## 🔍 Causa Raíz (MUY clara)

**Problema**: El shell predeterminado es `cmd.exe` y **no tiene timeout natural**.

Cuando ejecutas:
- `npm run build` → puede tardar >2 min y cmd espera eternamente
- `npm run dev` → **NUNCA termina** (es un servidor), cmd espera para siempre
- `node script.js` → si se cuelga, cmd tb se cuelga
- `ls -ltr` (Gemini) → es comando Linux, no existe en cmd.exe → error inmediato

Cada vez que Cline o Gemini ejecutan un comando que:
1. **Nunca termina** (servidores: npm run dev, node server.ts)
2. **Tarda demasiado** (npm install, npm run build)
3. **No existe en el shell actual** (comandos Linux en Windows)

...se quedan pegados esperando el output que NUNCA llega.

## 📊 Lo que identifiqué

| Síntoma | Causa | Afecta a |
|---------|-------|----------|
| Se cuelga en npm run build | Proceso tarda +2 min sin timeout | Cline |
| Se cuelga en npm run dev | Servidor NUNCA termina | Cline |
| Error "ls -ltr no se reconoce" | Comando Linux en cmd.exe | Gemini |
| Se queda "procesando" horas | Sin timeout ni watchdog | Ambos |

## 🛠️ Soluciones Disponibles

### Opción A (RECOMENDADA - Ya estaba funcionando):
Los scripts que ya creé y luego deshice:
- **safe-exec.ps1** → ejecuta cualquier comando con timeout REAL
- **watchdog.ps1** → mata procesos zombies automáticamente
- **npm.cmd shim** → intercepta npm y aplica timeout automático

✅ **Esto YA solucionaba el problema**. Lo desinstalé porque me lo pediste.

### Opción B (Ligera - solo dentro del proyecto):
Crear wrappers solo en `scripts/` que uses MANUALMENTE:
```
.\scripts\safe-exec.ps1 -Command "npm run build" -Timeout 120
```

### Opción C (La que tienes ahora - SIN protección):
Ninguna protección. Los comandos se cuelgan y hay que matarlos manualmente.

## ⚡ Solución Inmediata (cuando se cuelgue)

Abre PowerShell y mata los zombies:
```powershell
taskkill /IM node.exe /F 2>$null
taskkill /IM npm.cmd /F 2>$null
```

---

**Si quieres que esto deje de pasar, necesitas elegir entre Opción A o B.**