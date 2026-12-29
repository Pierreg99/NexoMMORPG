# NEXO · Godot

Native **Godot 4.6.3** exploration client for Android ARM64, Windows x86-64 and Linux x86-64. The client reads 46 GLBs and 24 worlds from the shared catalogs. The browser/MJS client remains a separate deployment option. This Godot version has **local progression**. Online accounts, ENet sessions and persistent MMORPG services are not implemented here.

## Run locally

From the repository root, prepare the generated assets using the repository's Godot sync tool, then import and launch:

```bash
python3 scripts/prepare-godot-assets.py
godot --headless --path godot --editor --import --quit
godot --path godot
```

The preparation script stages generated assets in `godot/Assets/` and `godot/Data/`. It verifies the local [landscape sources](landscape/manifest.json) before import. The project uses GL Compatibility.

## Wildlife and photography

Walk slowly toward the deer in Auralis to see them raise their heads. Running or attacking startles the herd from farther away. Look for winter foxes in Frostspire and Borealis, frogs in Tideglass and beetles in Emberforge.

Press **H** or open **Menü → Grafik → Anzeige → Fotomodus**. On foot, choose a nearby animal under **Motiv**. Try **Porträt**, **Ganzkörper** or **Panorama**, rotate the camera and save a PNG without the controls. **Zum Spiel** restores your previous camera. Adjust calls under **Steuerung → Komfort → Umgebung**.

[Images, simulation checks and mobile graphics](../docs/qa/GODOT_WILDLIFE.md)

## Touch layouts for PC and Android

Tap the gold arrows to switch between **Reise** and **Kampf**. Hold for 0.65 seconds to edit, or open **Menü → Steuerung → Touch → Touch-Tasten anpassen**. Drag an action onto another to swap positions and sizes. Select a skill slot and **Fähigkeit wählen** to bind a spell for this profile. Choose **Standard** inside the spellbook to follow the normal hotbar. **Speichern** applies both layouts. **Abbrechen**, Esc or gamepad B discards the draft.

Tap **Laufen** to follow the camera heading, then touch the stick to stop. Tap a visible enemy in the camera area to lock on or release. Slide a charging attack away from the button to cancel. Tap the Overdrive ring to show or fold the four ultimate abilities. [Screenshots and test guide](../docs/qa/GODOT_TOUCH.md)

## Echo counters and inputs

Parry or dodge just before impact, then attack within three seconds. Tap to deal 50% more damage and recover stamina on a hit, or hold to root nearby non-boss enemies. Open **Steuerung** for touch and controller settings, **Tasten** to rebind a keyboard or gamepad, and **Grafik** for profiles, world detail and display settings. Page Up / Down and the shoulder buttons change tabs. [Controls, XInput presets and tests](../docs/qa/GODOT_ECHO.md)

## Sternwacht

Open **Menü → Reise → Sternwacht** to start a local story in any of the 24 worlds. Read the marked stone, then follow a second signal at night (19:00–05:00) or defeat two patrols. Switch the tracked route at any time. On foot at the fire, use **E**, **Y** or **Aktion** to finish the story. Interact again to rest or open **Inventar → Lagerküche**. Time, recipes in effect and regional progress persist in the existing local save. Adjust ambience and effects in **Steuerung → Komfort**.

[Controls, rewards, captures and test commands](../docs/qa/GODOT_STERNWACHT.md)

## Package the game

Install Godot 4.6.3 Standard with matching export templates. Run these commands from the repository root with Godot on PATH.

```bash
python3 scripts/export-godot-desktop.py
python3 scripts/export-godot-android.py --android-sdk /path/to/android-sdk --java-home /path/to/java
```

| Platform | Output | Start |
|---|---|---|
| Windows x86-64 | `build/windows-godot/Nexo-Windows-x86_64.zip` | Extract the whole folder and start `Nexo.exe` next to `Nexo.pck`. |
| Linux x86-64 | `build/linux-godot/Nexo-Linux-x86_64.zip` | Extract, then run `./Nexo/Nexo.x86_64`. |
| Android ARM64 | `build/android-godot/Nexo-arm64-debug.apk` | Use the [SDK, signing and installation guide](../docs/GODOT_ANDROID.md). |

The desktop wrapper accepts `--target Windows` or `--target Linux` and writes SHA-256 files beside both archives. The Android wrapper requires Android SDK 36. The GitHub Actions workflow also offers manual desktop and APK builds.

## Planetary expeditions

Open **Menü → Reise → Zeitreise**. Pick a planet and an era, then confirm **Sprung**. The map and compass point to your time anchor. Selecting your current destination again turns the camera toward it. On foot, interact with **E**, **Y** on an Xbox controller or **Aktion** on touch. A second interaction can take you to the next chapter.

Each history progresses from **Vergangenheit** through **Gegenwart** to **Zukunft**. Visit the eras in any order. If you skip an event, the anchor directs you to the missing chapter. Each completed history grants 90 gold, 120 base XP and a local material once. Make room and retry if the bag or gold limit blocks collection. Campaign flags and inventory travel with you. Older saves start in the present.

[In-engine views, destinations and test procedure](../docs/qa/GODOT_PLANETS_TIME_TRAVEL.md)

## Included gameplay

| System | Current behavior |
|---|---|
| World | Twelve campaign regions, six additional realms and six planets. Ground collision follows shared heightfields. Each world has its own arrival site. |
| Exploration | Contiguous land borders, gates and star lifts, vehicles and dragon flight, map, wildlife, patrols, settlements and resource gathering |
| Campaign | Three guardian anchors per region, portal rewards of 50 essence once per region and an Endworld boss. Secure Hyper Dimension, Quantum Realms and Devil Haze Sky to enter Endworld. |
| Character | Four avatar meshes, 116 color presets, 18 hero classes and a separate choice of cosmetic style. Models remain stylized. |
| Combat | Weapon attacks, parrying, dodging, class skills, nine selectable abilities, gear and experience up to level 30 |
| Persistence | Local JSON with inventory, settings, character progress, world, active era and six separate histories |

## Graphics profiles

The first launch chooses a profile from device memory and CPU information. Adjust resolution, shadows, vegetation, distance, field of view or the frame limit in the menu. The limits below are settings. Device frame rates need separate measurements.

| Profile | Detail | 3D scale | MSAA | Frame limit |
|---|---|---|---|---|
| Akku | Low | 60% | Off | 30 |
| Mobil | Low | 80% | Off | 60 |
| Ausgewogen | Medium | 90% | 2× | 60 |
| Hoch | High | 100% | 2× | 60 |
| Ultra | High | 100% | 4× | Unlimited |

The terrain shader blends rock, soil and shoreline materials. Close trees use bark and masked foliage. Distant trees use baked views. Low detail uses the lightweight water path, medium detail adds shoreline depth and high detail adds screen reflections. High detail with shadows also enables contact shading. Reduced motion suppresses automatic camera motion and the warp flash.

### Earlier art passes

Precision Overdrive now covers all 26 shipped character/creature/mount/fauna models, including both demons, Phoenix, wildlife and the four archived blocky variants. Species-specific fittings reuse existing materials and preserve the actual buffers of all 139 affected animation clips. The native class selector provides ten cosmetic role kits on all four avatars; forty menu-driven, animated combinations and fresh-scene persistence pass. These are visual styles rather than new combat classes or 200 individual outfits. The shared species GLBs also reach MJS/Unreal sources; the procedural class selector/kits currently belong to Godot. [Coverage, actual frames and tests](../docs/qa/OVERDRIVE_SPECIES_CLASSES_2026-10-25.md)

The infernal pass adds original Sentinel and Archon GLBs (12,712 / 12,888 triangles), each with the existing five brute combat clips. Emberforge, Devil Haze Sky and Endworld use the Sentinel; Endworld replaces its boss visual with the Archon. Riftblade and Hellglaive are actual loot/equipment models with grip-aligned bone attachments, including generated attachments for the Scout pilots. Five realms receive masonry arches/ruins and armory racks. [Actual realm, model and equipment evidence](../docs/qa/INFERNAL_REALMS_2026-10-25.md)

Quantum Realms now has six animated research terraces, twin pylons, two energy-grid fields and hexagonal bases at its three existing anchors. Beveled cladding, continuous internal supports, service panels, vents, hexagonal bolt heads and separated deck plates add actual modeled detail. Two small 256px authored normal/roughness maps provide brushed alloy; photographic tread belongs to the decks. Floating structures are decorative landmarks outside the walking district. Performance hides transparent fields and fine fasteners/vents; reduced motion freezes the environment. [Actual close-up, realm gallery and profile checks](../docs/qa/QUANTUM_REALMS_2026-10-25.md)

The Precision Overdrive asset pass gives the three detailed avatars closed chamfered armor, a contoured helmet and inlaid emissive channels. That initial pass reduced their meshes from 41,044 to 21,240 triangles each; with the subsequent species fittings they now use 21,636 each, plus the selected native class kit. Eight dragons and two mount models receive rigged resonance modules. Materials use ordinary glTF PBR, including small 256px engineering normal/roughness maps, without a new runtime shader or profile setting. [Actual comparisons and validation](../docs/qa/PRECISION_OVERDRIVE_2026-10-24.md)

The earlier shared model-refinement pass covered the original 24 character/creature/mount/fauna GLBs: layered armor, curved skinned wing membranes, modeled feather/fur/toe details and baked fur/feather/skin/chitin surfaces. The four blocky alternatives retain their grid silhouettes and two-color palettes. All existing animation key/time buffers and skeleton orders are preserved. The complete 42-model runtime import, campaign and rendered world/profile checks pass with these sources. [Actual model comparisons and package evidence](../docs/qa/CHARACTERS_ANIMALS_2026-10-24.md)

## Controls

Photo mode (`H` or the menu button) now offers Portrait, Full body and Panorama lenses, a slow orbit and in-place Idle/Walk/Run playback with pause. Drag to frame the shot. Reduced motion suppresses automatic orbit. Saving a PNG briefly hides all controls and enemy labels, then restores the interface. Files go to `user://Screenshots`; the status shows the resolved path. On Android this is app-private storage, not automatic Gallery sharing. Returning to gameplay restores the previous camera and resumes normal animation. [Actual captures and integration checks](../docs/qa/CINEMATIC_CAMERA_2026-10-25.md)

| Action | Keyboard / mouse | Gamepad |
|---|---|---|
| Move / sprint | WASD or arrows / Shift | Left stick / left-stick click |
| Camera | Hold right mouse button and drag | Right stick |
| Jump | Space | A / bottom face |
| Anchor or portal | E, within reach | Y / top face |
| Attack / dodge / block | F / C / Ctrl | X / B / left trigger |
| Selected skill | Q | Right trigger |
| Phase step / shield | 1 / 2 | Right / left shoulder |
| Menu / photo mode | Esc / H | Start / Back |

On-screen controls provide movement, sprint, jump, interaction and skills. An additional finger can drag the free camera area while another finger moves or sprints. Focus loss clears held inputs. Menus expose world, avatar, color, skill, quality and inventory selections. Physical tablet comfort and thermal performance still require device testing.

## Verified tests

```bash
godot --headless --path godot --script res://tests/rules_test.gd
godot --headless --path godot --script res://tests/chronicle_test.gd
godot --headless --path godot --script res://tests/map_travel_test.gd
godot --headless --path godot --script res://tests/touch_test.gd
godot --headless --path godot --script res://tests/landscape_test.gd
godot --headless --path godot -- --smoke-test --smoke-report=/absolute/path/runtime-smoke.json
godot --headless --path godot --script res://tests/campaign_test.gd -- --campaign-report=/absolute/path/campaign-report.json
```

`godot --headless --path godot --script res://tests/worldscale_test.gd -- --worldscale-report=/absolute/path/worldscale.json` builds every region. It checks flora counts, clearings for every object, profile density, collider presence, wind and reduced motion, and triangle budgets. A real `CharacterBody3D` physically walks from camp to all anchors and the portal. The test also covers patrol experience, respawn, level-up and experience save/load. `res://tests/worldscale_capture.gd` (X11 display required) renders identical camp and vista frames of all twelve regions; `--baseline` records a comparison set.

`res://tests/skills_capture.gd` renders all 27 casts (9 abilities, 18 class skills) at the release of their own cast animation; run it with `--fixed-fps 30` so the effects keep step with the hand-advanced clock. `res://tests/creatures_capture.gd` renders every procedural animal, the fairy ring and a fairy close-up, and the six Nexus Warden designs. `python3 scripts/balance.py` prints the ability, class skill and class balance tables and fails when a value leaves its band.

**Large regions.** `python3 scripts/generate-terrain.py` writes the shared, eroded heightfields: `unreal/Content/Data/terrain.json` and `terrain/<region>.bin.gz`. `prepare-godot-assets.py` stages them into `godot/Data`. Without them the game keeps the former small terrain. `res://tests/landscape_capture.gd` renders an aerial view and a traveler's view of every region (`--regions=0,1,2` for a subset).

The smoke test checks 46 models, 145 animation clips, floor contact in all 24 worlds, the Endworld gate, skill cooldowns, carried items, touch routing and isolated save/reload. The campaign test completes the original twelve regions for 600 essence. Scripted positions and cooldowns allow reproducible runs. Play difficulty, sustained device performance and physical multitouch need hands-on testing.
