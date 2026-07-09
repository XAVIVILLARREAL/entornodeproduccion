<#
.SYNOPSIS
  Punto de restauración automático para ciclo CI/CD.
  Guarda el estado de git y permite revertir si algo falla.

.DESCRIPTION
  save:    Crea un tag y stash del estado actual (CHECKPOINT)
  drop:    Elimina el checkpoint (TODO OK)
  restore: Restaura el checkpoint (ALGO FALLÓ)
  status:  Muestra el estado actual

.PARAMETER Action
  Acción: save, drop, restore, o status (default: save)

.EXAMPLE
  .\scripts\git-checkpoint.ps1 save
  .\scripts\git-checkpoint.ps1 drop
  .\scripts\git-checkpoint.ps1 restore
  .\scripts\git-checkpoint.ps1 status
#>
param([string]$Action = "save")

$CheckpointDir = ".git-checkpoints"

function Save-Checkpoint {
    $ts = Get-Date -Format "yyyyMMdd-HHmmss"
    $tag = "checkpoint-$ts"
    $msg = "AUTO-CHECKPOINT-$ts"

    New-Item -ItemType Directory -Path $CheckpointDir -Force | Out-Null

    # Tag del HEAD actual
    git tag -f $tag HEAD 2>&1 | Out-Null
    Set-Content -Path "$CheckpointDir/last-tag" -Value $tag

    # Stash de cambios sin commit
    $hasChanges = (git status --short 2>$null) -ne ""
    if ($hasChanges) {
        git stash push -m $msg 2>&1 | Out-Null
        if ($LASTEXITCODE -eq 0) {
            Set-Content -Path "$CheckpointDir/last-stash" -Value $msg
            Write-Output "📦 Checkpoint guardado: $msg → tag $tag"
        } else {
            Write-Output "⚠️  Tag $tag creado (stash omitido: sin cambios nuevos)"
        }
    } else {
        Remove-Item "$CheckpointDir/last-stash" -ErrorAction SilentlyContinue
        Write-Output "📦 Working tree limpio — tag $tag creado"
    }
}

function Drop-Checkpoint {
    $stashFile = "$CheckpointDir/last-stash"
    if (Test-Path $stashFile) {
        $stashMsg = Get-Content $stashFile
        $stashList = git stash list 2>$null
        $match = $stashList | Select-String $stashMsg | Select-Object -First 1
        if ($match) {
            $stashRef = ($match -split ':')[0]
            git stash drop $stashRef 2>&1 | Out-Null
            Write-Output "🗑️  Stash eliminado: $stashMsg"
        }
        Remove-Item $stashFile -Force -ErrorAction SilentlyContinue
    }

    # Limpiar tags de checkpoint
    $tags = git tag -l 'checkpoint-*' 2>$null
    if ($tags) {
        $count = ($tags | Measure-Object).Count
        $tags | ForEach-Object { git tag -d $_ 2>&1 | Out-Null }
        Write-Output "🗑️  $count tags de checkpoint eliminados"
    }

    Remove-Item $CheckpointDir -Recurse -Force -ErrorAction SilentlyContinue
    Write-Output "🗑️  Checkpoint eliminado — cambios confirmados"
}

function Restore-Checkpoint {
    Write-Output "⚠️  Restaurando al último checkpoint..."

    # Restaurar stash
    $stashFile = "$CheckpointDir/last-stash"
    if (Test-Path $stashFile) {
        $stashMsg = Get-Content $stashFile
        $stashList = git stash list 2>$null
        $match = $stashList | Select-String $stashMsg | Select-Object -First 1
        if ($match) {
            $stashRef = ($match -split ':')[0]
            git stash pop $stashRef 2>$null
            if ($LASTEXITCODE -ne 0) {
                git stash apply $stashRef 2>$null
            }
            Write-Output "↩️  Stash restaurado: $stashMsg"
        }
    }

    # Restaurar tag
    $tagFile = "$CheckpointDir/last-tag"
    if (Test-Path $tagFile) {
        $tag = Get-Content $tagFile
        $tagExists = git tag -l $tag 2>$null
        if ($tagExists) {
            git reset --hard $tag 2>&1 | Out-Null
            Write-Output "↩️  HEAD restaurado a $tag"
        }
    }

    Drop-Checkpoint
}

function Status-Checkpoint {
    Write-Output "📦 Checkpoints:"
    $tagFile = "$CheckpointDir/last-tag"
    $stashFile = "$CheckpointDir/last-stash"
    if (Test-Path $tagFile) { Write-Output "  🏷️  Tag: $(Get-Content $tagFile)" }
    else { Write-Output "  🏷️  Sin tag activo" }
    if (Test-Path $stashFile) { Write-Output "  📋 Stash: $(Get-Content $stashFile)" }
    else { Write-Output "  📋 Sin stash" }
    $tags = git tag -l 'checkpoint-*' 2>$null
    if ($tags) { Write-Output "  Tags:"; $tags | ForEach-Object { Write-Output "    $_" } }
    else { Write-Output "  (sin tags checkpoint)" }
}

switch ($Action.ToLower()) {
    "save"    { Save-Checkpoint }
    "drop"    { Drop-Checkpoint }
    "restore" { Restore-Checkpoint }
    "status"  { Status-Checkpoint }
    default   { Write-Output "Uso: $0 {save|drop|restore|status}" }
}
