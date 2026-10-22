# Nexus Scout Full/Mini — QA evidence & release gates

**Issue:** [#23](https://github.com/Pierreg99/NexoMMORPG/issues/23) · **Initial status:** BLOCKED / NOT GAME-READY · **Last design update:** 2026-10-22

This is a test *protocol*, not a record of successful hardware tests. Keep `data/character-pilot-models.json` set to `3d-pilot-not-game-ready` until all gates have evidence. The existing CI runner issue [#9](https://github.com/Pierreg99/NexoMMORPG/issues/9) is independent of asset quality.

## Minimal order

1. On a real desktop GPU, launch local server from repository root (`python3 -m http.server 8000`) and visit `http://localhost:8000/client/play-glb.html?qa=1&avatar=nexus-scout-full-pilot&dragon=neralyth`. Confirm actual Chrome WebGL2 device in `chrome://gpu`, Full/Mini appearance, Idle/Walk/Run, orbit and E interaction, no unhandled console errors or fallback. Record screen capture, GPU model, browser version and commit SHA. Source requires internet access to Three.js CDN.
2. Run from repo root: `(cd tools/validate && npm ci)`, `node scripts/check-nexus-pilot.mjs`, `node tools/validate/validate-pilot.mjs`. Save `build/nexus-scout-validator-report.json`, with both pilots at E0/W0. Errors **and warnings** now fail the semantic gate.
3. In Blender, import both original GLBs; examine bind pose and 16 joint weights, scrub Idle/Walk/Run and inspect deformation, head/limbs/cape and orientation. Export into *separate* files, re-import, rerun Khronos validation on exported files, compare counts and clips; capture screenshots and exact Blender version.
4. On Android Chrome on the same LAN (`http://<PC-LAN-IP>:8000/client/play-glb.html?... `), repeat Full/Mini load, touch controls, camera and interaction. After warmup, capture minimum 2-minute FPS/framerate traces each, GLB loading duration and memory indicators; note device model, GPU, OS, browser, resolution and thermal condition. Project target: stable 30 FPS on stated mid-range hardware, not a measured result.
5. Load-switch Full/Mini at least 30 times on desktop and Android, measuring `renderer.info.memory` counts and Chrome performance traces before/after GC and idle. No sustained growth after warmup; distinguish renderer allocation counts from real GPU memory. Rejected stale loads and skinned skeleton disposal are covered in client code but require a runtime test.
6. Fix [CI runner #9](https://github.com/Pierreg99/NexoMMORPG/issues/9), secure truly executed steps/logs and passed static/Khronos checks. Obtain art/IP review and only then consider `production-approved` / `game-ready`.

## Optional automated browser preflight (NOT device certification)

```bash
# Chrome must be accessible and able to load Three.js from jsDelivr
(cd tools/validate && npm ci)
CHROME_PATH=/path/to/chrome node tools/validate/pilot-browser-smoke.mjs --shots build/pilot-shots
# Diagnostic only; --headless is NOT proof of a hardware GPU
```

The smoke visits both real pilot GLBs, checks WebGL2, SkinnedMesh/16 joints, animation transitions and 20 repeated switches, screenshots and JSON to `build/pilot-browser-report.json`. Successful smoke is *not* a substitute for full 30-switch/soak, Blender, Android or human review. `gpuUnverified` indicates missing/ambiguous hardware evidence. A failed browser start or missing WebGL2 must remain a failed test.

## Evidence record — fill after real execution

| Gate | Status | Evidence required | Owner/device/commit |
|---|---|---|---|
| Desktop Full + Mini render/animation/orbit/E/console | PENDING | video/screenshots, browser console, GPU output, SHA | — |
| Khronos validator E0/W0 (both) | PENDING | `build/nexus-scout-validator-report.json` | — |
| Blender import, all joints, deformations, roundtrip | PENDING | .blend/test GLBs, screenshots, validated exports | — |
| Android Full/Mini, touch, 2 min FPS/loads | PENDING | profile, traces, screenshots and device metadata | — |
| 30+ switches, geometry/texture + long-run memory | PENDING | before/after counters, memory trace and analysis | — |
| Runner and actual CI steps green | BLOCKED (#9) | workflow URL, steps and artifacts | — |
| Art/IP, UX and production review | PENDING | reviewer/date/signoff | — |

**Do not close Issue #23 or change the pilot status based on source-code checks, a static GLB test, screenshots with a fallback capsule, an emulator, SwiftShader or reports without original device provenance.**


## Ergänzung: verbesserte GLB-Binärchecks (22.10.2026)

`node scripts/check-nexus-pilot.mjs` prüft künftig neben Containergröße, Meshes und Animationsnamen auch **konkrete Buffer-/Accessor-Grenzen**, Dreieckindices, Jointreferenzen, normierte Weights, 16 Inverse-Bind-Matrizen, streng steigende Animationstimestamps und normierte Rotationsquaternionen. Es schreibt die pro Pilot dokumentierten Zähler und einen SHA-256-Fingerprint in `build/nexus-scout-binary-audit.json`. Die GitHub-Actions-GLB-Pipeline führt diesen **ohne npm-/Blender-Abhängigkeit ausführbaren Schnelltest vor Blender** aus und lädt den JSON-Report als Artefakt hoch.

**Eingeschränkter unabhängiger Preflight:** Das PR-#26-Checkprogramm wurde in einem isolierten JS-Kontext mit deterministisch **neu generierten** Nexus-Scout-Full-/Mini-GLB-Bytes ausgeführt. Beide Prüfsätze bestanden dort: 180.760/180.700 Bytes, je 2.498 Vertices, 3.096 Dreiecke, 16 Joints und die drei Clips `Idle`, `Walk`, `Run`. Dieser Preflight überprüft *nicht* die originalen GitHub-Binärblobs, liefert *keine* echte Node-/GitHub-Actions-Ausführung und ist *kein* offizieller Khronos-Validator-/Blender-/GPU-/Android-Nachweis.

**Aktuelle CI-Fix-Eingrenzung:** In `.github/workflows/client-smoke.yml` wurden außerdem wörtliche `\\n`-Zeichen in drei YAML-Step-Zeilen entfernt. Das war ein eigenständiger Workflow-Syntaxfehler, zusätzlich zum früher belegten Runner-Problem #9. Die echte Behebung wird erst durch einen anschließend tatsächlich laufenden Job nachgewiesen.
