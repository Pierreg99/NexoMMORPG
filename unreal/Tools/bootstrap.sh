#!/usr/bin/env bash
# UE_ROOT must point to an installed Unreal 5.6 engine. No credentials or engine downloads are assumed.
set -euo pipefail
nexo_project="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ -z "${UE_ROOT:-}" ]]; then
  echo 'Set UE_ROOT to your Unreal Engine 5.6 directory. The engine is not included in this repository.' >&2
  exit 2
fi
nexo_editor="$UE_ROOT/Engine/Binaries/Linux/UnrealEditor-Cmd"
nexo_build="$UE_ROOT/Engine/Build/BatchFiles/Linux/Build.sh"
[[ -x "$nexo_editor" && -f "$nexo_build" ]] || { echo 'UE_ROOT does not contain a Linux Unreal Editor and build tool.' >&2; exit 2; }
"${BLENDER:-blender}" --background --factory-startup --python-exit-code 1 --python "$nexo_project/Tools/prepare_assets.py" --
bash "$nexo_build" NexoMMORPGEditor Linux Development "$nexo_project/NexoMMORPG.uproject" -WaitMutex
"$nexo_editor" "$nexo_project/NexoMMORPG.uproject" -run=pythonscript -script="$nexo_project/Tools/import_assets.py" -unattended -nosplash
"$nexo_editor" "$nexo_project/NexoMMORPG.uproject" -run=pythonscript -script="$nexo_project/Tools/ue_smoke.py" -unattended -nosplash
python3 "$nexo_project/Tests/test_data.py" --require-prepared
python3 - "$nexo_project" <<'PY_CHECK'
import json,sys
from pathlib import Path
root=Path(sys.argv[1])/'Saved/NexoQA'
for name,expected in [('import-report.json','unreal-import-pass'),('asset-smoke-report.json','unreal-asset-smoke-pass')]:
    report=json.loads((root/name).read_text())
    if report.get('status')!=expected:raise SystemExit('Failed Unreal evidence gate: '+name)
print('Unreal build/import/asset smoke completed; runtime and networking acceptance remain separate.')
PY_CHECK
