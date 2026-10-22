# Konzeptkarten — Modeling Reference für die 3D-Pipeline

> **Automatisch generiert.** Quelle: `data/concept-art/brief-*.json` · Stilvertrag:
> [`docs/CONCEPT_ART_STYLE.md`](../../../docs/CONCEPT_ART_STYLE.md) · Prüfung:
> [`scripts/check-concept-art.mjs`](../../../scripts/check-concept-art.mjs).
> Nicht von Hand editieren — stattdessen `node scripts/build-concept-index.mjs` ausführen.

Dieses Verzeichnis enthält **2D-Modellierungs-Referenzen** für die 3D-Pipeline: **74 Konzeptblätter in 9 Gruppen** (8 Regionsbatches mit je 8 Konzepten, 1 Kreaturenpaket mit 10 Konzepten). Jedes Blatt liegt als **SVG-Quelle** und als **PNG-Vorschau** (420 × 620) vor; dazu kommt je Gruppe ein Kontaktbogen als SVG und PNG (1600 × 740).

Die Blätter beschreiben Silhouette, Massenverteilung, Palettenlogik und Clip-Liste — also die **Designeingabe für das Modelling in Blender** (`docs/ASSET_PIPELINE.md`). Sie sind **keine GLB-Modelle, keine Texturen und kein Gameplay**. Die 100 Charakter-Skins unter `assets/characters/skins/` sind ein eigenständiger Bestand mit eigenem Layout; die 3D-Modelle in `assets/models/` sind weiterhin prozedurale Platzhalter.

Alle Links in dieser Datei sind **relativ zu diesem Verzeichnis** notiert (Repository-Wurzel: `assets/models/concepts/`).

## Gruppenübersicht

| Gruppe | Region | Element | Palette | Konzepte | Kontaktbogen |
|---|---|---|---|---:|---|
| `auralis-nexus-origins` | Auralis Basin | Nexus | `#3BD2E7` `#284C7D` `#DAE7EC` `#5AF0FC` | 8 | [SVG](batch-auralis-nexus-origins-contact-sheet.svg) · [PNG](batch-auralis-nexus-origins-contact-sheet.png) |
| `celestial-reaches` | Celestial Reaches | Astral | `#161D3F` `#7654C8` `#E8CD6F` `#A9B8FF` | 8 | [SVG](batch-celestial-reaches-contact-sheet.svg) · [PNG](batch-celestial-reaches-contact-sheet.png) |
| `emberforge-embers` | Emberforge Range | Fire | `#EB6070` `#60283E` `#ECBB7F` `#FF9770` | 8 | [SVG](batch-emberforge-embers-contact-sheet.svg) · [PNG](batch-emberforge-embers-contact-sheet.png) |
| `frostspire-peaks` | Frostspire Peaks | Frost | `#E9FFFF` `#3C4D8A` `#9ED1F7` `#F6FFFF` | 8 | [SVG](batch-frostspire-peaks-contact-sheet.svg) · [PNG](batch-frostspire-peaks-contact-sheet.png) |
| `nexo-creatures` | Nexo | Multi | `#3BD2E7` `#284C7D` `#DAE7EC` `#5AF0FC` | 10 | [SVG](batch-nexo-creatures-contact-sheet.svg) · [PNG](batch-nexo-creatures-contact-sheet.png) |
| `sunscar-expanse` | Sunscar Expanse | Storm | `#D6A452` `#2F6F7C` `#F4D35E` `#74E0E7` | 8 | [SVG](batch-sunscar-expanse-contact-sheet.svg) · [PNG](batch-sunscar-expanse-contact-sheet.png) |
| `tideglass-tides` | Tideglass Isles | Water | `#588DE7` `#653AAA` `#E2E6FE` `#61EBDC` | 8 | [SVG](batch-tideglass-tides-contact-sheet.svg) · [PNG](batch-tideglass-tides-contact-sheet.png) |
| `umbral-mire` | Umbral Mire | Shadow | `#8460D0` `#25263E` `#D7A3E4` `#FF6DA8` | 8 | [SVG](batch-umbral-mire-contact-sheet.svg) · [PNG](batch-umbral-mire-contact-sheet.png) |
| `verdant-canopy` | Verdant Canopy | Nature | `#559563` `#243C2B` `#D2B357` `#8CE9A1` | 8 | [SVG](batch-verdant-canopy-contact-sheet.svg) · [PNG](batch-verdant-canopy-contact-sheet.png) |

## Gruppen

Die Silhouetten sind auf etwa 90 Zeichen gekürzt. Wo eine Gruppe eine gemeinsame Beschreibung voranstellt (so das Kreaturenpaket), zeigt die Tabelle nur den unterscheidenden Teil — der einleitende Satz steht dann im Brief.

### `auralis-nexus-origins` — Nexus Origins

Region: **Auralis Basin** · Element: **Nexus** · 8 Konzepte · Palette: `#3BD2E7` `#284C7D` `#DAE7EC` `#5AF0FC`

![Kontaktbogen Nexus Origins](batch-auralis-nexus-origins-contact-sheet.png)

[Kontaktbogen als SVG](batch-auralis-nexus-origins-contact-sheet.svg) · [als PNG](batch-auralis-nexus-origins-contact-sheet.png)

| Datei | Name | Rolle | Silhouette | Clips |
|---|---|---|---|---|
| [`nexus-scout.svg`](nexus-scout.svg) · [PNG](nexus-scout.png) | Nexus Scout | Guardian | Lean upright figure in a short armoured cape with a wide compass disc locked across the… | Idle, Walk, Run |
| [`auralis-blade.svg`](auralis-blade.svg) · [PNG](auralis-blade.png) | Auralis Blade | Duelist | Tall narrow figure with a split glaive held low and a slit visor, coat tails cut into… | Idle, Walk, Run |
| [`portal-warden.svg`](portal-warden.svg) · [PNG](portal-warden.png) | Portal Warden | Sentinel | Broad square-shouldered figure framed by a freestanding arch of floating stone segments… | Idle, Walk, Run |
| [`whisperwood-ranger.svg`](whisperwood-ranger.svg) · [PNG](whisperwood-ranger.png) | Whisperwood Ranger | Scout | Light long-limbed figure with a single leaf-shaped shoulder cape and a tall straight… | Idle, Walk, Run |
| [`prismglass-artisan.svg`](prismglass-artisan.svg) · [PNG](prismglass-artisan.png) | Prismglass Artisan | Artisan | Stout figure with a faceted backpack of cut glass shards and a three-lens head harness… | Idle, Walk, Run |
| [`starwell-mender.svg`](starwell-mender.svg) · [PNG](starwell-mender.png) | Starwell Mender | Healer | Flowing layered robe with no visible legs and a single orb hovering above the open hands. | Idle, Walk, Run |
| [`rune-loom-weaver.svg`](rune-loom-weaver.svg) · [PNG](rune-loom-weaver.png) | Rune Loom Weaver | Arcanist | Wrapped figure in a split waist cloak with flat sigil plates orbiting the bound forearms. | Idle, Walk, Run |
| [`whisperwood-stag.svg`](whisperwood-stag.svg) · [PNG](whisperwood-stag.png) | Whisperwood Stag | Mount | Lean four-legged stag with a low crystal antler rack and a ridge of faceted plates along… | Idle, Walk, Run, Attack_A |

### `celestial-reaches` — Celestial Reaches

Region: **Celestial Reaches** · Element: **Astral** · 8 Konzepte · Palette: `#161D3F` `#7654C8` `#E8CD6F` `#A9B8FF`

![Kontaktbogen Celestial Reaches](batch-celestial-reaches-contact-sheet.png)

[Kontaktbogen als SVG](batch-celestial-reaches-contact-sheet.svg) · [als PNG](batch-celestial-reaches-contact-sheet.png)

| Datei | Name | Rolle | Silhouette | Clips |
|---|---|---|---|---|
| [`celestial-archer.svg`](celestial-archer.svg) · [PNG](celestial-archer.png) | Celestial Archer | Duelist | Slim figure with an asymmetric recurve bow arcing past the head and a wing-shaped… | Idle, Walk, Run |
| [`starfall-cartographer.svg`](starfall-cartographer.svg) · [PNG](starfall-cartographer.png) | Starfall Cartographer | Wayfinder | Upright figure with a large astrolabe ring orbiting the torso and a scroll of charts… | Idle, Walk, Run |
| [`astral-herald.svg`](astral-herald.svg) · [PNG](astral-herald.png) | Astral Herald | Herald | Tall figure with a six-pointed star mantle and a lunar horned headdress, arms opened wide. | Idle, Walk, Run |
| [`orbit-warden.svg`](orbit-warden.svg) · [PNG](orbit-warden.png) | Orbit Warden | Guardian | Broad figure enclosed in a floating armillary shell of two crossed rings. | Idle, Walk, Run |
| [`starweaver.svg`](starweaver.svg) · [PNG](starweaver.png) | Starweaver | Arcanist | Slender figure with long trailing sleeves and a shard crown, one eye replaced by a… | Idle, Walk, Run |
| [`astral-mender.svg`](astral-mender.svg) · [PNG](astral-mender.png) | Astral Mender | Healer | Figure in a split waist cloak with a crescent halo floating over the bowed head. | Idle, Walk, Run |
| [`zenith-courier.svg`](zenith-courier.svg) · [PNG](zenith-courier.png) | Zenith Courier | Rider | Lean courier on a tall four-legged beast with high thin legs and a short comet tail. | Idle, Walk, Run |
| [`starvane-moth.svg`](starvane-moth.svg) · [PNG](starvane-moth.png) | Starvane Moth | Mount | Broad six-winged moth with a luminous abdomen and feathered antennae, wings held open… | Idle, Walk, Run, Fly |

### `emberforge-embers` — Emberforge

Region: **Emberforge Range** · Element: **Fire** · 8 Konzepte · Palette: `#EB6070` `#60283E` `#ECBB7F` `#FF9770`

![Kontaktbogen Emberforge](batch-emberforge-embers-contact-sheet.png)

[Kontaktbogen als SVG](batch-emberforge-embers-contact-sheet.svg) · [als PNG](batch-emberforge-embers-contact-sheet.png)

| Datei | Name | Rolle | Silhouette | Clips |
|---|---|---|---|---|
| [`ashen-forgemaster.svg`](ashen-forgemaster.svg) · [PNG](ashen-forgemaster.png) | Ashen Forgemaster | Artisan | Broad forge-master with a slab hammer shouldered onto one side and a back rack of… | Idle, Walk, Run |
| [`cinder-scout.svg`](cinder-scout.svg) · [PNG](cinder-scout.png) | Cinder Scout | Scout | Slight long-limbed runner in a tattered ash cape with a single long ember plume trailing… | Idle, Walk, Run |
| [`magma-warden.svg`](magma-warden.svg) · [PNG](magma-warden.png) | Magma Warden | Bulwark | Stocky sentinel standing behind a broad molten-slab shield, with black basalt spikes… | Idle, Walk, Run |
| [`ember-priest.svg`](ember-priest.svg) · [PNG](ember-priest.png) | Ember Priest | Healer | Robed figure with no visible legs, a high collar of heat and a single ember lantern… | Idle, Walk, Run |
| [`pyre-duelist.svg`](pyre-duelist.svg) · [PNG](pyre-duelist.png) | Pyre Duelist | Duelist | Lean forward-leaning duelist with a split ribbon-blade held low and one long burning… | Idle, Walk, Run |
| [`forge-guardian.svg`](forge-guardian.svg) · [PNG](forge-guardian.png) | Forge Guardian | Guardian | Massive square-shouldered guardian behind a great round tower shield, head sunk deep… | Idle, Walk, Run |
| [`spark-ranger.svg`](spark-ranger.svg) · [PNG](spark-ranger.png) | Spark Ranger | Rider | Light rider in a high standing collar with a coiled spark-whip and a satchel of glowing… | Idle, Walk, Run |
| [`volcanic-herald.svg`](volcanic-herald.svg) · [PNG](volcanic-herald.png) | Volcanic Herald | Summoner | Tall ceremonial figure with a wide flared mantle and a cracked lava staff crowned by a… | Idle, Walk, Run |

### `frostspire-peaks` — Frostspire Peaks

Region: **Frostspire Peaks** · Element: **Frost** · 8 Konzepte · Palette: `#E9FFFF` `#3C4D8A` `#9ED1F7` `#F6FFFF`

![Kontaktbogen Frostspire Peaks](batch-frostspire-peaks-contact-sheet.png)

[Kontaktbogen als SVG](batch-frostspire-peaks-contact-sheet.svg) · [als PNG](batch-frostspire-peaks-contact-sheet.png)

| Datei | Name | Rolle | Silhouette | Clips |
|---|---|---|---|---|
| [`frost-sentinel.svg`](frost-sentinel.svg) · [PNG](frost-sentinel.png) | Frostspire Sentinel | Sentinel | Broad upright figure with a wing-shaped collar of ice plates and a long halberd carried… | Idle, Walk, Run |
| [`glacial-warden.svg`](glacial-warden.svg) · [PNG](glacial-warden.png) | Glacial Warden | Guardian | Hunched heavy figure behind a wide faceted shield plate, cracked crystal spine ridge… | Idle, Walk, Run |
| [`rime-runner.svg`](rime-runner.svg) · [PNG](rime-runner.png) | Rime Runner | Scout | Forward-leaning figure in a short fur-trimmed coat with a single ice-shard pauldron and… | Idle, Walk, Run |
| [`glacier-mender.svg`](glacier-mender.svg) · [PNG](glacier-mender.png) | Glacier Mender | Healer | Long layered robe of broad polygonal folds with a hanging snow-lantern held out on one… | Idle, Walk, Run |
| [`rimeweaver.svg`](rimeweaver.svg) · [PNG](rimeweaver.png) | Rimeweaver | Arcanist | Tall thin figure with sleeves bound tight and a ring of crystal facets floating level… | Idle, Walk, Run |
| [`shardcutter.svg`](shardcutter.svg) · [PNG](shardcutter.png) | Shardcutter | Duelist | One-armed fighter with a heavy asymmetric ice axe resting on a single shoulder. | Idle, Walk, Run |
| [`glacier-cartographer.svg`](glacier-cartographer.svg) · [PNG](glacier-cartographer.png) | Glacier Cartographer | Wayfinder | Upright wrapped figure with a wide flared survey collar and a rolled chart tube strapped… | Idle, Walk, Run |
| [`glacierback-ox.svg`](glacierback-ox.svg) · [PNG](glacierback-ox.png) | Glacierback Ox | Mount | Stocky four-legged beast with a blunt blocky horn crown and glacier-white back plates. | Idle, Walk, Run, Attack_A |

### `nexo-creatures` — Nexo Creatures

Region: **Nexo** · Element: **Multi** · 10 Konzepte · Palette: `#3BD2E7` `#284C7D` `#DAE7EC` `#5AF0FC`

![Kontaktbogen Nexo Creatures](batch-nexo-creatures-contact-sheet.png)

[Kontaktbogen als SVG](batch-nexo-creatures-contact-sheet.svg) · [als PNG](batch-nexo-creatures-contact-sheet.png)

| Datei | Name | Rolle | Silhouette | Clips |
|---|---|---|---|---|
| [`neralyth.svg`](neralyth.svg) · [PNG](neralyth.png) | Neralyth, Tideweaver | Support/Control | … its silhouette carried by turquoise fin-crests fanning from the cheeks and a violet… | Idle, Walk, Run, Fly, Attack_A, Hit, Death |
| [`pyrax.svg`](pyrax.svg) · [PNG](pyrax.png) | Pyrax, Ashwing | Burst/Bruiser | … marked by a ridge of cracked magma spikes along the spine and a pair of heavy curved… | Idle, Walk, Run, Fly, Attack_A, Hit, Death |
| [`cryovar.svg`](cryovar.svg) · [PNG](cryovar.png) | Cryovar, Frosthorn | Tank/Slow | … built as a broad low block under a glacier-white back shield with blunt crystal horns. | Idle, Walk, Run, Fly, Attack_A, Hit, Death |
| [`sylvara.svg`](sylvara.svg) · [PNG](sylvara.png) | Sylvara, Rootkeeper | Healer/Zone | … its outline shaped by a branching leaf-weave antler rack and a mossy frill along the… | Idle, Walk, Run, Fly, Attack_A, Hit, Death |
| [`nocthyr.svg`](nocthyr.svg) · [PNG](nocthyr.png) | Nocthyr, Duskscale | Assassin/Debuff | … a lean hunched frame crowned with a row of flat shadow spines and a narrow low head. | Idle, Walk, Run, Fly, Attack_A, Hit, Death |
| [`voltaryn.svg`](voltaryn.svg) · [PNG](voltaryn.png) | Voltaryn, Stormpiercer | Mobility/Burst | … a sleek gliding body with a forked lightning-bolt tail tip and a pair of straight bolt… | Idle, Walk, Run, Fly, Attack_A, Hit, Death |
| [`astraeon.svg`](astraeon.svg) · [PNG](astraeon.png) | Astraeon, Starwarden | Raid Boss | … an enormous scaled body wearing a crown of six upright horns and a starfield ridge… | Idle, Walk, Run, Fly, Attack_A, Hit, Death |
| [`terragon.svg`](terragon.svg) · [PNG](terragon.png) | Terragon, Stoneback | Guardian/Control | … a massive stone-plated bulk with a low blunt head, stubby crystal knobs and thick… | Idle, Walk, Run, Fly, Attack_A, Hit, Death |
| [`nyxflame.svg`](nyxflame.svg) · [PNG](nyxflame.png) | Nyxflame, Neon Phoenix | Flying Companion | Bipedal phoenix with a beaked skull, a crest of three flame plumes, three-part wings on… | Idle, Walk, Run, Fly, WingFlap, Attack_A, Hit, Death |
| [`nexo-explorer-01.svg`](nexo-explorer-01.svg) · [PNG](nexo-explorer-01.png) | Nexus Explorer | Player Avatar | Upright humanoid explorer built from the standard slots: a helmeted head under a short… | Idle, Walk, Run |

### `sunscar-expanse` — Sunscar Expanse

Region: **Sunscar Expanse** · Element: **Storm** · 8 Konzepte · Palette: `#D6A452` `#2F6F7C` `#F4D35E` `#74E0E7`

![Kontaktbogen Sunscar Expanse](batch-sunscar-expanse-contact-sheet.png)

[Kontaktbogen als SVG](batch-sunscar-expanse-contact-sheet.svg) · [als PNG](batch-sunscar-expanse-contact-sheet.png)

| Datei | Name | Rolle | Silhouette | Clips |
|---|---|---|---|---|
| [`storm-caller.svg`](storm-caller.svg) · [PNG](storm-caller.png) | Storm Caller | Summoner | Tall figure with a wide wing-shaped collar and a staff cradling a captive spark above… | Idle, Walk, Run |
| [`sunscar-wardmaster.svg`](sunscar-wardmaster.svg) · [PNG](sunscar-wardmaster.png) | Sunscar Wardmaster | Guardian | Square-shouldered figure with an angular kite shield and a horned helm, feet planted wide. | Idle, Walk, Run |
| [`stormrunner.svg`](stormrunner.svg) · [PNG](stormrunner.png) | Stormrunner | Rider | Lean rider crouched over a long-necked fast beast with a wind scarf streaming behind. | Idle, Walk, Run |
| [`arclancer.svg`](arclancer.svg) · [PNG](arclancer.png) | Arc Lancer | Duelist | Tall narrow figure split by a double-ended spear with a storm pennant hanging from the… | Idle, Walk, Run |
| [`dunescribe.svg`](dunescribe.svg) · [PNG](dunescribe.png) | Dunescribe | Artisan | Stout figure with a heavy condenser backpack and a wraparound visor in place of a face. | Idle, Walk, Run |
| [`skyscout.svg`](skyscout.svg) · [PNG](skyscout.png) | Skyscout | Scout | Lean climber with a folded kite-shaped glider strapped at the hip and one arm raised in… | Idle, Walk, Run |
| [`sunscar-mender.svg`](sunscar-mender.svg) · [PNG](sunscar-mender.png) | Sunscar Mender | Healer | Figure in a long layered robe with a dust veil over the face and a floating orb above… | Idle, Walk, Run |
| [`skyscar-kestrel.svg`](skyscar-kestrel.svg) · [PNG](skyscar-kestrel.png) | Skyscar Kestrel | Mount | Broad-chested raptor with a forked tail and chevron wing plates set along the back. | Idle, Walk, Run, Fly |

### `tideglass-tides` — Tideglass

Region: **Tideglass Isles** · Element: **Water** · 8 Konzepte · Palette: `#588DE7` `#653AAA` `#E2E6FE` `#61EBDC`

![Kontaktbogen Tideglass](batch-tideglass-tides-contact-sheet.png)

[Kontaktbogen als SVG](batch-tideglass-tides-contact-sheet.svg) · [als PNG](batch-tideglass-tides-contact-sheet.png)

| Datei | Name | Rolle | Silhouette | Clips |
|---|---|---|---|---|
| [`tideweaver-adept.svg`](tideweaver-adept.svg) · [PNG](tideweaver-adept.png) | Tideweaver Adept | Tidecaller | Tall robed adept with wide floating sleeves and a spiral of water rings orbiting both… | Idle, Walk, Run |
| [`coral-guardian.svg`](coral-guardian.svg) · [PNG](coral-guardian.png) | Coral Guardian | Guardian | Broad-shouldered shrine guard with branching coral growths rising from the back plate… | Idle, Walk, Run |
| [`abyssal-diver.svg`](abyssal-diver.svg) · [PNG](abyssal-diver.png) | Abyssal Diver | Scout | Slim diver with a round glass helm, twin air flasks on the back and a single trailing… | Idle, Walk, Run |
| [`pearl-oracle.svg`](pearl-oracle.svg) · [PNG](pearl-oracle.png) | Pearl Oracle | Healer | Serene veiled figure wrapped in hanging pearl strands, one open hand holding a glowing… | Idle, Walk, Run |
| [`wave-dancer.svg`](wave-dancer.svg) · [PNG](wave-dancer.png) | Wave Dancer | Duelist | Bare-armed dancer with twin curved foam blades and one long ribbon of cloth trailing… | Idle, Walk, Run |
| [`reef-warden.svg`](reef-warden.svg) · [PNG](reef-warden.png) | Reef Warden | Artisan | Stocky smith hunched over a coral anvil, a heavy coral hammer resting on the shoulder… | Idle, Walk, Run |
| [`mist-ranger.svg`](mist-ranger.svg) · [PNG](mist-ranger.png) | Mist Ranger | Rider | Light rider with a low sea-horse head crest, a long ribbon rein and a spray of hanging… | Idle, Walk, Run |
| [`leviathan-herald.svg`](leviathan-herald.svg) · [PNG](leviathan-herald.png) | Leviathan Herald | Herald | Serpentine sea creature with a long eel-like body, a tall dorsal fin crest and a broad… | Idle, Walk, Run |

### `umbral-mire` — Umbral Mire

Region: **Umbral Mire** · Element: **Shadow** · 8 Konzepte · Palette: `#8460D0` `#25263E` `#D7A3E4` `#FF6DA8`

![Kontaktbogen Umbral Mire](batch-umbral-mire-contact-sheet.png)

[Kontaktbogen als SVG](batch-umbral-mire-contact-sheet.svg) · [als PNG](batch-umbral-mire-contact-sheet.png)

| Datei | Name | Rolle | Silhouette | Clips |
|---|---|---|---|---|
| [`shadow-seeker.svg`](shadow-seeker.svg) · [PNG](shadow-seeker.png) | Shadow Seeker | Scout | Lean hooded figure whose veil-mask splits into two long trailing strips. | Idle, Walk, Run |
| [`umbral-dancer.svg`](umbral-dancer.svg) · [PNG](umbral-dancer.png) | Umbral Dancer | Duelist | Bare-armed figure with mirrored wrist blades and a rigid fan of mirror shards at the… | Idle, Walk, Run |
| [`marshwarden.svg`](marshwarden.svg) · [PNG](marshwarden.png) | Marshwarden | Guardian | Hunched figure behind a wide reed-fan shield with a water-black cloak dragging at the… | Idle, Walk, Run |
| [`lantern-bearer.svg`](lantern-bearer.svg) · [PNG](lantern-bearer.png) | Umbral Lantern Bearer | Support | Stooped figure in a long layered robe holding a pink lantern on a long chain in front of… | Idle, Walk, Run |
| [`gloamhexer.svg`](gloamhexer.svg) · [PNG](gloamhexer.png) | Gloamhexer | Mage | Slim figure with a horn-like crest and a single hex crystal suspended over the raised… | Idle, Walk, Run |
| [`fractalist.svg`](fractalist.svg) · [PNG](fractalist.png) | Aurora Fractalist | Arcanist | Upright symmetrical figure with mirrored shoulder plates and a halo of split crystal… | Idle, Walk, Run |
| [`mirror-herald.svg`](mirror-herald.svg) · [PNG](mirror-herald.png) | Mirror Herald | Herald | Tall figure with a wing-shaped collar of dark feathers and a long ribbon standard on one… | Idle, Walk, Run |
| [`duskwing.svg`](duskwing.svg) · [PNG](duskwing.png) | Duskwing | Beast | Low four-legged reptile with tall fin-sails along the back and a lamp-lit throat pouch. | Idle, Walk, Run, Fly |

### `verdant-canopy` — Verdant Canopy

Region: **Verdant Canopy** · Element: **Nature** · 8 Konzepte · Palette: `#559563` `#243C2B` `#D2B357` `#8CE9A1`

![Kontaktbogen Verdant Canopy](batch-verdant-canopy-contact-sheet.png)

[Kontaktbogen als SVG](batch-verdant-canopy-contact-sheet.svg) · [als PNG](batch-verdant-canopy-contact-sheet.png)

| Datei | Name | Rolle | Silhouette | Clips |
|---|---|---|---|---|
| [`verdant-guardian.svg`](verdant-guardian.svg) · [PNG](verdant-guardian.png) | Verdant Guardian | Guardian | Broad figure with an arc-shaped crest of root ribs rising clear of the back and a… | Idle, Walk, Run |
| [`rootbinder.svg`](rootbinder.svg) · [PNG](rootbinder.png) | Rootbinder | Healer | Slim figure with a spiral root mask for a head and a glowing seed orb cradled at the… | Idle, Walk, Run |
| [`canopy-scout.svg`](canopy-scout.svg) · [PNG](canopy-scout.png) | Canopy Scout | Scout | Light climber with bare forearms, a leaf-shaped hood and a rope-spool harness at the hip. | Idle, Walk, Run |
| [`spineback-rider.svg`](spineback-rider.svg) · [PNG](spineback-rider.png) | Spineback Rider | Rider | Lean rider crouched on a broad low spined boar whose single horn rises past the rider's… | Idle, Walk, Run |
| [`grove-sentinel.svg`](grove-sentinel.svg) · [PNG](grove-sentinel.png) | Grove Sentinel | Sentinel | Narrow upright figure with a branch-woven spear and a bark-shell plate standing off the… | Idle, Walk, Run |
| [`bloomcaller.svg`](bloomcaller.svg) · [PNG](bloomcaller.png) | Bloomcaller | Summoner | Slender figure with a diadem of open blossoms and a trailing vine skirt that hides the… | Idle, Walk, Run |
| [`canopy-herald.svg`](canopy-herald.svg) · [PNG](canopy-herald.png) | Canopy Herald | Herald | Wide figure under a huge split-feather cloak with a horned mask for a head. | Idle, Walk, Run |
| [`heartroot-stag.svg`](heartroot-stag.svg) · [PNG](heartroot-stag.png) | Heartroot Stag | Mount | Tall four-legged elk with long legs and a spiral-root antler rack, leaf-shard fur along… | Idle, Walk, Run, Attack_A |

## Verknüpfung zu den 100 Charakter-Skins

Der frühere, handgeschriebene Index dieses Verzeichnisses benannte zehn Konzepte mit kurzen Kurznamen. Die Blätter selbst sind inzwischen neu gezeichnet; die Kurznamen werden hier gegen den 100er-Skin-Katalog (`data/character-skins-v1.json`) aufgelöst. Die Auflösung erfolgt beim Erzeugen dieser Datei automatisch über Name- und ID-Übereinstimmung — der Katalog hat einige Skins umbenannt, deshalb steht in der Spalte *Match*, ob der Kurzname noch identisch ist.

| Legacy-Kurzname | Skin-ID | Skin-Name | Match | Skin-Konzept (SVG) |
|---|---|---|---|---|
| `nexus-scout` | `chr-nexus-scout-001` | Nexus Scout | identisch | [chr-nexus-scout-001.svg](../../characters/skins/concepts/chr-nexus-scout-001.svg) |
| `ember-warden` | `chr-ember-warden-002` | Ember Warden | identisch | [chr-ember-warden-002.svg](../../characters/skins/concepts/chr-ember-warden-002.svg) |
| `tide-mystic` | `chr-tide-mystic-003` | Tide Mystic | identisch | [chr-tide-mystic-003.svg](../../characters/skins/concepts/chr-tide-mystic-003.svg) |
| `shadow-seeker` | `chr-shadow-seeker-004` | Shadow Seeker | identisch | [chr-shadow-seeker-004.svg](../../characters/skins/concepts/chr-shadow-seeker-004.svg) |
| `frost-sentinel` | `chr-frostspire-sentinel-005` | Frostspire Sentinel | umbenannt | [chr-frostspire-sentinel-005.svg](../../characters/skins/concepts/chr-frostspire-sentinel-005.svg) |
| `verdant-guardian` | `chr-verdant-rootbinder-006` | Verdant Rootbinder | umbenannt | [chr-verdant-rootbinder-006.svg](../../characters/skins/concepts/chr-verdant-rootbinder-006.svg) |
| `storm-caller` | `chr-sunscar-stormrunner-007` | Sunscar Stormrunner | umbenannt | [chr-sunscar-stormrunner-007.svg](../../characters/skins/concepts/chr-sunscar-stormrunner-007.svg) |
| `umbral-dancer` | `chr-tideglass-coral-dancer-010` | Tideglass Coral Dancer | umbenannt | [chr-tideglass-coral-dancer-010.svg](../../characters/skins/concepts/chr-tideglass-coral-dancer-010.svg) |
| `celestial-archer` | `chr-astral-cartographer-008` | Astral Cartographer | umbenannt | [chr-astral-cartographer-008.svg](../../characters/skins/concepts/chr-astral-cartographer-008.svg) |
| `auralis-blade` | `chr-terragon-stonekeeper-009` | Terragon Stonekeeper | umbenannt | [chr-terragon-stonekeeper-009.svg](../../characters/skins/concepts/chr-terragon-stonekeeper-009.svg) |

## Grenzen / was das nicht ist

Ein Konzeptblatt ist eine **flache 2D-Referenz**: Silhouette, Massen, Farblogik und Clip-Liste. Daraus entsteht später in Blender ein riggtes Mesh mit Texturen und Animationen. Die Blätter selbst sind **keine GLB-Dateien, keine Texturen, keine UV-Maps und kein Gameplay-Content**; sie belegen keinen Fertigungsgrad. Der Bestand an spielbaren 3D-Skins bleibt bei **0** — die GLBs in `assets/models/` sind prozedurale Platzhalter, und die 74 Blätter hier ersetzen weder Modelling noch Rigging, Animation oder Runtime-Integration.

## Reproduktion

```bash
# 1. SVG -> PNG-Vorschauen neu rendern (benötigt rsvg-convert auf PATH)
node scripts/render-concept-pngs.mjs --all

# 2. Konzeptvertrag prüfen (Brief, SVG, PNG, Palette, Metadaten)
node scripts/check-concept-art.mjs

# 3. Dieses Verzeichnis neu erzeugen
node scripts/build-concept-index.mjs

# 3b. Nur prüfen, ob die Indexdatei auf dem Stand der Briefs ist
node scripts/build-concept-index.mjs --check
```

Die Briefs in `data/concept-art/` sind die Quelle der Wahrheit; die SVG-Dateien und ihre PNG-Vorschauen sind daraus abgeleitet. Wer ein Blatt ändert, ändert zuerst den Brief.
