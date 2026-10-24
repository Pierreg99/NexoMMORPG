# NEXO · Godot

Native **Godot 4.6.3** exploration client for Android ARM64 and desktop. It uses the same 42 GLB sources and twelve world definitions as the Unreal migration. The browser/MJS client remains a separate deployment option. This Godot version has **local progression**; accounts, ENet sessions and persistent MMORPG services are not implemented here.

## Run locally

From the repository root, prepare the generated assets using the repository's Godot sync tool, then import and launch:

```bash
python3 scripts/prepare-godot-assets.py
godot --headless --path godot --editor --import --quit
godot --path godot
```

The GLBs, physical texture JPGs and shared catalogs are copied into generated `godot/Assets/` and `godot/Data/` directories. They are reproducible build inputs rather than duplicate tracked binaries. The Compatibility renderer supports a mobile GLES3 baseline. Android starts with the Performance profile; desktop starts with Balanced. [Android APK setup, export and device checks](../docs/GODOT_ANDROID.md)

## Included gameplay

| System | Current behavior |
|---|---|
| Twelve regions | Procedural terrain with actual collision, physical ground textures, sky/fog, camp assets, fauna, guardians and a companion dragon |
| Four new regions | Hyper Dimension's rotating cube frames, Quantum Realms' orbitals, Devil Haze Sky's floating islands and an additional Endworld |
| Player selection | Four existing avatar meshes with Idle/Walk/Run; 100 color presets on existing geometry |
| Abilities | Nine selectable area abilities with individual cooldowns, shield, phase step, damage/root behavior and animated visual effects |
| Campaign progression | Defeat three guardians, activate their anchors, then claim the portal's 50 essence once per region |
| Endworld | Opens after Hyper Dimension, Quantum Realms and Devil Haze Sky are claimed; adds a stronger Nexus guardian |
| Inventory | Eleven item types, carried-item display and healing through food/potions |
| Settings | Performance/Balanced/Cinematic, reduced environmental motion and a HUD photo mode |
| Persistence | Local JSON save for region, avatar/palette, inventory, equipment, settings and once-only progression |

Mount models appear as animated camp fauna; riding is not implemented. Items are displayed as carried props, rather than a complete fitted armor system. The 100 palettes and the separate 2D Full/Mini concept sheets are not 200 unique finished outfits. The existing procedural models and this rendered prototype are not a completed photorealistic asset production.

## Controls

| Action | Keyboard / mouse | Gamepad |
|---|---|---|
| Move / sprint | WASD or arrows / Shift | Left stick / left-stick click |
| Camera | Hold right mouse button and drag | Right stick |
| Jump | Space | A / bottom face |
| Anchor or portal | E, within reach | B / right face |
| Selected skill | Q | X / left face |
| Phase step / shield | 1 / 2 | Right / left shoulder |
| Menu / photo mode | Esc / H | Start / Back |

On-screen controls provide movement, sprint, jump, interaction and skills. An additional finger can drag the free camera area while another finger moves or sprints. Focus loss clears held inputs. Menus expose world, avatar, color, skill, quality and inventory selections. Physical tablet comfort and thermal performance still require device testing.

## Verified tests

```bash
godot --headless --path godot --script res://tests/rules_test.gd
godot --headless --path godot --script res://tests/smoke_test.gd -- --smoke-report=/absolute/path/runtime-smoke.json
```

The rule test exercises 2,167 terrain samples, distances, unique rewards, cooldowns and the Endworld gate. The actual Godot scene smoke imports all 42 models and checks all 135 nonempty animation clips; builds twelve native regions; requires real terrain floor contact after physics settles; instantiates four avatars; checks all nine skill cooldowns and eleven carried items; tests independent touch pointers/focus reset; and writes/reloads an isolated temporary save without duplicating essence. Failed checks produce a nonzero process exit. Test saves never overwrite the normal player save.

These engine-level headless checks do not prove Android installation, physical multitouch, frame rate, battery life or public online functionality. Rendered desktop captures and actual APK/signature evidence are recorded separately by the repository's QA/build tooling. A produced APK still needs installation and a complete run on the Xiaomi Pad 7.
