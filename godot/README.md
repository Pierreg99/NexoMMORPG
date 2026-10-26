# NEXO · Godot

Native **Godot 4.6.3** exploration client for Android ARM64 and desktop. It uses the same 46 GLB sources and twelve world definitions as the Unreal migration. The browser/MJS client remains a separate deployment option. This Godot version has **local progression**; accounts, ENet sessions and persistent MMORPG services are not implemented here.

## Run locally

From the repository root, prepare the generated assets using the repository's Godot sync tool, then import and launch:

```bash
python3 scripts/prepare-godot-assets.py
godot --headless --path godot --editor --import --quit
godot --path godot
```

The GLBs, physical texture JPGs, authored architecture PNGs and shared catalogs are copied into generated `godot/Assets/` and `godot/Data/` directories. They are reproducible build inputs rather than duplicate tracked binaries. The Compatibility renderer supports a mobile GLES3 baseline. Android starts with the Performance profile; desktop starts with Balanced. [Android APK setup, export and device checks](../docs/GODOT_ANDROID.md)

## Included gameplay

| System | Current behavior |
|---|---|
| Twelve regions | Indexed 128×128 procedural terrain with actual collision, slope rock, patch tint and wet shorelines; physical ground textures, sky/fog, camp assets, fauna, guardians and a companion dragon |
| Worldscale flora | 18 procedural geometry kinds in twelve region kits (38,110 objects) from the shared `worldscale.json`; chunked MultiMeshes, wind, profile density, clear camp/objective trails and colliding trunks/rocks |
| Wild patrols and levels | Three to five roaming patrols per region with aggro, leash and 45 s respawn; experience from patrols and guardians over 30 levels (+8 health, +4 % ability damage each); patrols never grant items or essence |
| Four new regions | Hyper Dimension's rotating cube frames, Quantum Realms' orbitals, Devil Haze Sky's floating islands and an additional Endworld |
| Player selection | Four existing avatar meshes with Idle/Walk/Run; 100 color presets; ten selectable cosmetic class kits attached to the animated chest |
| Abilities | Nine selectable area abilities with individual cooldowns, shield, phase step, damage/root behavior and animated visual effects |
| Campaign progression | Journal tracks all twelve regions; HUD and a world marker guide to the nearest guardian/anchor, final boss or portal; each region grants 50 essence once |
| Endworld | Opens after Hyper Dimension, Quantum Realms and Devil Haze Sky are claimed; adds a stronger Nexus guardian |
| Inventory | Thirteen item types; Riftblade/Hellglaive attach at the animated hand on all four avatars, other items use the carried display; food/potions heal |
| Settings | Performance/Balanced/Cinematic, reduced environmental motion and a HUD photo mode |
| Persistence | Local JSON save for region, avatar/palette/class style, inventory, equipment, settings, experience, defeated guardians/boss and once-only progression; earlier v1 saves remain readable and load at level 1 |

Mount models appear as animated camp fauna; riding is not implemented. Items are displayed as carried props, rather than a complete fitted armor system. The 100 palettes and the separate 2D Full/Mini concept sheets are not 200 unique finished outfits. The existing procedural models and this rendered prototype are not a completed photorealistic asset production.

## Graphics profiles

The Worldscale pass scatters region-specific grass, flowers, ferns, shrubs, broadleaf trees, conifers, palms, cacti, reeds, mushrooms, crystals, basalt, logs, coral and stones. These are real vertex-colored geometry rather than texture cards. Performance shows 25 % of the non-colliding objects, Balanced 60 % and Cinematic all, each with shorter view distances on lower profiles. Colliding kinds stay identical in every profile. A Compatibility-renderer pitfall is handled explicitly: MultiMesh instance colors multiply vertex colors, so every instance gets white plus a small custom-data tint. All triangles are wound clockwise against their authored normals. [Actual before/after frames, budgets and tests](../docs/qa/WORLDSCALE_2026-10-25.md)

The stylized-realism pass adds static layered cloud skies aligned with the sun, coherent rotated terrain albedo/normal/roughness blending, softer water highlights and subtle rim treatment on imported materials. Texture maps and GLB animation data remain intact. Performance disables clouds, the second terrain PBR sample and rim light, including palette copies. [Actual before/after frames and all 36 world/profile checks](../docs/qa/STYLIZED_REALISM_2026-10-25.md). This is an incremental native rendering pass, not a claim of Genshin-level production art.

Precision Overdrive now covers all 26 shipped character/creature/mount/fauna models, including both demons, Phoenix, wildlife and the four archived blocky variants. Species-specific fittings reuse existing materials and preserve the actual buffers of all 139 affected animation clips. The native class selector provides ten cosmetic role kits on all four avatars; forty menu-driven, animated combinations and fresh-scene persistence pass. These are visual styles rather than new combat classes or 200 individual outfits. The shared species GLBs also reach MJS/Unreal sources; the procedural class selector/kits currently belong to Godot. [Coverage, actual frames and tests](../docs/qa/OVERDRIVE_SPECIES_CLASSES_2026-10-25.md)

The infernal pass adds original Sentinel and Archon GLBs (12,712 / 12,888 triangles), each with the existing five brute combat clips. Emberforge, Devil Haze Sky and Endworld use the Sentinel; Endworld replaces its boss visual with the Archon. Riftblade and Hellglaive are actual loot/equipment models with grip-aligned bone attachments, including generated attachments for the Scout pilots. Damage still comes from existing abilities; no weapon melee system is implemented. Five realms receive masonry arches/ruins and armory racks. [Actual realm, model and equipment evidence](../docs/qa/INFERNAL_REALMS_2026-10-25.md)

Quantum Realms now has six animated research terraces, twin pylons, two energy-grid fields and hexagonal bases at its three existing anchors. Beveled cladding, continuous internal supports, service panels, vents, hexagonal bolt heads and separated deck plates add actual modeled detail. Two small 256px authored normal/roughness maps provide brushed alloy; photographic tread belongs to the decks. Floating structures are decorative landmarks outside the walking district. Performance hides transparent fields and fine fasteners/vents; reduced motion freezes the environment. [Actual close-up, realm gallery and profile checks](../docs/qa/QUANTUM_REALMS_2026-10-25.md)

The Precision Overdrive asset pass gives the three detailed avatars closed chamfered armor, a contoured helmet and inlaid emissive channels. That initial pass reduced their meshes from 41,044 to 21,240 triangles each; with the subsequent species fittings they now use 21,636 each, plus the selected native class kit. Eight dragons and two mount models receive rigged resonance modules. Materials use ordinary glTF PBR, including small 256px engineering normal/roughness maps, without a new runtime shader or profile setting. [Actual comparisons and validation](../docs/qa/PRECISION_OVERDRIVE_2026-10-24.md)

The earlier shared model-refinement pass covered the original 24 character/creature/mount/fauna GLBs: layered armor, curved skinned wing membranes, modeled feather/fur/toe details and baked fur/feather/skin/chitin surfaces. The four blocky alternatives retain their grid silhouettes and two-color palettes. All existing animation key/time buffers and skeleton orders are preserved. The complete 42-model runtime import, campaign and rendered world/profile checks pass with these sources. [Actual model comparisons and package evidence](../docs/qa/CHARACTERS_ANIMALS_2026-10-24.md)

The native graphics pass uses saturated, view-dependent energy shading, region-specific sky/fog, a cool fill light and local anchor/portal lights. Physical terrain keeps its normal and roughness maps, with a second broad albedo sample to reduce repetition. Water uses layered ripple normals and a Fresnel term; lava reuses the existing rock color/normal maps for its crust. Terrain, water, energy, Quantum fields and atmosphere use small procedural shaders. No new texture pack is required.

| Setting | Performance | Balanced | Cinematic |
|---|---|---|---|
| Shadowless anchor/portal lights | 0 | 2 | 4 |
| Extra directional fill light | Off | On | On |
| Additional broad terrain sample | Off | On | On |
| MSAA | Off | 2× | 4× |

Reduced environmental motion now also freezes water and lava. Actual coastal frames at different game times are pixel-identical with this setting. These are rendering budgets, not measured tablet performance. [Actual before/after graphics evidence and capture command](../docs/qa/GODOT_GRAPHICS_2026-10-24.md)

## Controls

Photo mode (`H` or the menu button) now offers Portrait, Full body and Panorama lenses, a slow orbit and in-place Idle/Walk/Run playback with pause. Drag to frame the shot. Reduced motion suppresses automatic orbit. Saving a PNG briefly hides all controls and enemy labels, then restores the interface. Files go to `user://Screenshots`; the status shows the resolved path. On Android this is app-private storage, not automatic Gallery sharing. Returning to gameplay restores the previous camera and resumes normal animation. [Actual captures and integration checks](../docs/qa/CINEMATIC_CAMERA_2026-10-25.md)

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
godot --headless --path godot --script res://tests/campaign_test.gd -- --campaign-report=/absolute/path/campaign-report.json
```

`godot --headless --path godot --script res://tests/worldscale_test.gd -- --worldscale-report=/absolute/path/worldscale.json` builds every region. It checks flora counts, clearings for every object, profile density, collider presence, wind and reduced motion, and triangle budgets. A real `CharacterBody3D` physically walks from camp to all anchors and the portal. The test also covers patrol experience, respawn, level-up and experience save/load. `res://tests/worldscale_capture.gd` (X11 display required) renders identical camp and vista frames of all twelve regions; `--baseline` records a comparison set.

`res://tests/skills_capture.gd` renders all 27 casts (9 abilities, 18 class skills) at the release of their own cast animation; run it with `--fixed-fps 30` so the effects keep step with the hand-advanced clock. `res://tests/creatures_capture.gd` renders every procedural animal, the fairy ring and a fairy close-up, and the six Nexus Warden designs. `python3 scripts/balance.py` prints the ability, class skill and class balance tables and fails when a value leaves its band.

**Large regions.** `python3 scripts/generate-terrain.py` writes the shared, eroded heightfields: `unreal/Content/Data/terrain.json` and `terrain/<region>.bin.gz`. `prepare-godot-assets.py` stages them into `godot/Data`. Without them the game keeps the former small terrain. `res://tests/landscape_capture.gd` renders an aerial view and a traveler's view of every region (`--regions=0,1,2` for a subset).

The rule test exercises 2,167 terrain samples, distances, unique rewards, cooldowns, the Endworld gate and the 30-level experience curve. The actual Godot scene smoke imports all 46 models and checks all 145 nonempty animation clips; builds twelve native regions; requires real terrain floor contact after physics settles; instantiates four avatars; checks all nine skill cooldowns and eleven carried items; tests independent touch pointers/focus reset; and writes/reloads an isolated temporary save without duplicating essence. Failed checks produce a nonzero process exit. Test saves never overwrite the normal player save.

These engine-level headless checks do not prove Android installation, physical multitouch, frame rate, battery life or public online functionality. Rendered desktop captures and actual APK/signature evidence are recorded separately by the repository's QA/build tooling. A produced APK still needs installation and a complete run on the Xiaomi Pad 7.

The separate campaign test completes all twelve regions through production damage, cooldown, anchor and portal methods, including the Endworld boss. It checks 600 total essence, rejected duplicate rewards, persistence of defeated guardians before anchor activation, final-boss persistence before portal claim, and fresh-scene disk continuation. Positions and cooldown time are scripted; this checks gameplay integration rather than real-time difficulty or human navigation. Test saves are isolated from the normal player save. [Campaign evidence and actual journal capture](../docs/qa/GODOT_CAMPAIGN_2026-10-24.md)
