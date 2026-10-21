# 🐉 Drachen-Kodex v0.1

**Designstatus:** neun unveröffentlichte Konzeptkreaturen, davon **acht Drachen und ein Phönix**; keinerlei fertige GLB-Dateien oder funktionierende Skills im Repository.

| ID | Name | Element | Silhouette & Palette | Heimat | Spielrolle | Seltenheit | Skills | Evolution | Loot | Mount/Boss |
|---|---|---|---|---|---|---|---|---|---|---|
| `neralyth` | Neralyth, Tideweaver | Wasser | langer S-förmiger Hals, türkise Geweihe, violette Mähne, weiße Brust, Goldflossen | Tideglass | Support / Control | Legendary | Tidal Veil, Undertow | Ripple → Tideweaver → Leviathan | Aqua Pearl | Water mount (late) |
| `pyrax` | Pyrax, Ashwing | Feuer | obsidianschwarze Platten, bernsteinrote Membranflügel | Emberforge | Bruiser / Burst | Rare | Ember Dive, Magma Pulse | Spark → Ashwing → Inferno | Ember Core | Field boss |
| `cryovar` | Cryovar, Frosthorn | Frost | gedrungener Vierbeiner, gletscherweiße Rückenpanzer | Frostspire | Tank / Slow | Rare | Frost Wall, Glacial Rush | Rime → Frosthorn → Glacier | Frost Rune | Mount (late) |
| `sylvara` | Sylvara, Rootkeeper | Natur | hirschartige Wald-Drachenform, Blattgeweih | Verdant | Heal / Zone | Epic | Verdant Bloom, Root Snare | Bud → Rootkeeper → Eldergrove | Heartwood Seed | World encounter |
| `nocthyr` | Nocthyr, Duskscale | Schatten | schlanker Flugdrachen, irisierende schwarze Schuppen | Umbral | Assassin / Debuff | Epic | Shadowstep, Eclipse Fang | Shade → Duskscale → Nightfall | Umbral Shard | Dungeon boss |
| `voltaryn` | Voltaryn, Stormpiercer | Sturm | gelb-blauer Gleiter mit Gabelschwanz | Sunscar | Mobility / Burst | Epic | Arc Lance, Cyclone | Static → Stormpiercer → Tempest | Stormglass | Aerial mount (late) |
| `astraeon` | Astraeon, Starwarden | Astral | hohes sechsflügeliges Sternwesen, kosmisch-violett | Celestial | Raid boss | Mythic | Gravity Well, Starfall | Dormant → Warden → Ascendant | Astral Sigil | **Boss only** |
| `terragon` | Terragon, Stoneback | Erde | massiver erdiger Vierbeiner mit Kristallpanzer | Auralis | Guardian / Control | Common | Stone Ward, Tremor | Pebble → Stoneback → Monolith | Geo Crystal | Tutorial encounter / future mount |
| `nyxflame` | Nyxflame, Neon Phoenix | Seelenfeuer | schwarze Federn, neonpinkes Feuer, ausladende Flügel, Flammenschweif | Emberforge | Flying companion / burst | Mythic | Soulflare, Ember Rebirth | Ember → Neon Phoenix → Everflame | Rosefire Feather | Rare event; **kein Drache** |

## Art Direction

**Neralyth:** edler Wasserdrache, türkisblau-violett-weiß-gold, schlanke dynamische Körperform, vier klar getrennte Gliedmaßen, langer biegsamer Schwanz, Wasserenergie auf separater VFX-Schicht. Die frühere User-Referenz illustriert die Richtung, **ist noch kein lizenziertes oder verarbeitetes 3D-Modell**.

**Nyxflame:** tiefschwarzes Federkleid mit stark magentafarbenem Feuer, gebogener roter Schnabel, markante Kammflammen, zwei Flügel, zwei rot beschuppte Greiffüße. Anatomie als Vogel riggen, **kein Humanoid-Rig**.

**Mindestanforderung Kreaturen:** 360° lesbare Silhouette; 3 einzigartige Merkmale; Primär-/Sekundärfarbe; geschlossenes, riggbares Mesh; getrennte Effekte; mindestens Idle, Move, Attack, Hit, Death; beim Phönix zusätzlich WingFlap, beim Wasserdrache TailSwim.

## Gameplay / Lore-Regeln

- Ein Element ist eine **mechanische Identität**: Wasser kontrolliert, Feuer brennt, Frost verlangsamt, Natur heilt, Schatten schwächt, Sturm beschleunigt, Erde schützt, Astral verändert Arenaregeln.
- Seltenheit beschreibt primär Auffindbarkeit und Quest-Relevanz, **nicht** automatisch stärkere PvP-Werte.
- Evolutionen brauchen jeweils eine **unterscheidbare Silhouette**, erhalten aber möglichst kompatible Rig-Familien.
- Bindung/„Fangen“ soll über Quests, Vertrauen und Fähigkeiten funktionieren, ohne Pay-to-win.
- Alle Werte aus `data/dragons.json` sind **vorläufige Designwerte**, kein Balancing.
- Keine unautorisierte Übernahme konkreter Monster aus bestehenden Marken; Motive neu entwerfen.

## Asset Checkliste

- [ ] Front-/Side-/Back-Turnaround
- [ ] High-poly source und Retopologie
- [ ] UVs und PBR-Maps
- [ ] Skeleton + weight painting
- [ ] Named animations
- [ ] Standalone GLB und Validierungsbericht
- [ ] Drei LOD-Stufen / Web-Profiling
- [ ] Provenance- und Rechtehinweis
