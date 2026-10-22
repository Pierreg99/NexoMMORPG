#!/usr/bin/env bash
# Regenerates every GLB in assets/models/ with headless Blender, then validates them.
# Usage: tools/build_models.sh [--only id1,id2] [--save-blend build/blend] [--skip-validate]
# Writes assets/models/<id>.glb, assets/models/catalog.json (generated) and, for full builds, models-report.json.
# Env:   BLENDER=/path/to/blender (default: blender on PATH; tested with Blender 4.5.9 LTS)
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BLENDER="${BLENDER:-blender}"
VALIDATE=1
ARGS=()
IDS=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --skip-validate) VALIDATE=0; shift ;;
    --only) ARGS+=("$1" "$2"); IDS=(--ids "$2"); shift 2 ;;
    --save-blend) ARGS+=("$1" "$2"); shift 2 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done
command -v "$BLENDER" >/dev/null || { echo "Blender not found. Install Blender 4.5 LTS or set BLENDER=/path/to/blender" >&2; exit 1; }
echo "== $("$BLENDER" --background --factory-startup --version 2>/dev/null | head -1)"
"$BLENDER" --background --factory-startup --python-exit-code 1 \
  --python "$ROOT/tools/blender/build_models.py" -- --repo "$ROOT" "${ARGS[@]}" 2>&1 \
  | grep -E '^\[nexo\]|Error|Traceback|^  File' || true
[[ ${PIPESTATUS[0]} -eq 0 ]] || { echo "Blender build failed" >&2; exit 1; }
if [[ $VALIDATE -eq 1 ]]; then
  [[ -d "$ROOT/tools/validate/node_modules/gltf-validator" ]] || (cd "$ROOT/tools/validate" && npm ci --no-audit --no-fund --silent)
  node "$ROOT/tools/validate/validate-models.mjs" --repo "$ROOT" --catalog "$ROOT/assets/models/catalog.json" "${IDS[@]}" \
    $([[ ${#IDS[@]} -eq 0 ]] && echo --report "$ROOT/assets/models/models-report.json")
fi
