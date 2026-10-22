#!/usr/bin/env bash
# Renders preview PNGs of the built GLBs with headless Blender (Cycles CPU) into assets/models/previews/<id>.png,
# compresses them (pngquant if installed, else Pillow quantize) and refreshes the generated catalog.
# Usage: tools/render_previews.sh [--only id1,id2] [--size 1024] [--samples 48]
# Env:   BLENDER=/path/to/blender (tested with Blender 4.5.9 LTS)
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BLENDER="${BLENDER:-blender}"
OUT="$ROOT/assets/models/previews"
ARGS=(); IDS=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --only) ARGS+=("$1" "$2"); IDS=(--ids "$2"); shift 2 ;;
    --size|--samples) ARGS+=("$1" "$2"); shift 2 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done
mkdir -p "$OUT"
"$BLENDER" --background --factory-startup --python-exit-code 1 \
  --python "$ROOT/tools/blender/render_previews.py" -- --repo "$ROOT" --out assets/models/previews "${ARGS[@]}" 2>&1 \
  | grep -E '^\[nexo\]|Error|Traceback|^  File' || true
[[ ${PIPESTATUS[0]} -eq 0 ]] || { echo "Blender render failed" >&2; exit 1; }
python3 "$ROOT/tools/blender/compress_png.py" "$OUT"
[[ -d "$ROOT/tools/validate/node_modules/gltf-validator" ]] || (cd "$ROOT/tools/validate" && npm ci --no-audit --no-fund --silent)
node "$ROOT/tools/validate/validate-models.mjs" --repo "$ROOT" --catalog "$ROOT/assets/models/catalog.json" "${IDS[@]}" >/dev/null
echo "previews + catalog updated"
