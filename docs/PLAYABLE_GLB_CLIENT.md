# 🐉 Auralis GLB-Testlevel – 22.10.2026

**Pfad:** `client/play-glb.html` · **Stand:** Implementierung im Repository, **noch kein bestätigter Browser-/Android-Test**.

## Starten

```bash
cd NexoMMORPG
python3 -m http.server 8000
# http://localhost:8000/client/play-glb.html
```

Ein aktives Internet ist erforderlich, weil Three.js 0.169.0 und die zugehörigen GLTFLoader-/OrbitControls-Module über jsDelivr geladen werden. Ein reiner `file://`-Aufruf reicht wegen Modul- und GLB-Fetch nicht.

## Technische Funktionen

- Liest ausschließlich `assets/models/catalog.json`; nur sichere relative `assets/models/<id>.glb`-Pfade.
- Wählt katalogisierte Avatare und Kreaturen (Standard `nexo-explorer-01` / `neralyth`).
- Lädt echte Binär-GLB-Dateien mit Three.js `GLTFLoader`; die Animationen nutzen `AnimationMixer`.
- Bewegt den Spieler mit WASD/Pfeiltasten und Shift-Sprint; folgt mit gedämpfter Orbit-Kamera.
- Synthetisches Auralis-Blockout mit Bäumen, Weg und Nexus-Ring.
- Drücke E innerhalb der Interaktionsdistanz für eine **lokale Kontaktmeldung**.
- Touch-Steuerung für Bewegung und Kontakt.
- Bei GLB-Ladefehlern wird **sichtbar ein Platzhalter** gezeigt und der Status kennzeichnet den Fehler; kein stillschweigendes Erfolgsversprechen.

## URL-Beispiele

- `/client/play-glb.html`
- `/client/play-glb.html?avatar=nexo-explorer-01&dragon=neralyth`
- Für Einzelmodell/Animationsclip: `/client/models-viewer.html?model=nyxflame&clip=WingFlap`

## Prüfung / nächste Gates

```bash
node --test scripts/test-glb-playground.mjs
```

Der Test prüft Quellstruktur, Eingaben und reale Katalog-IDs. Damit ist **nicht** nachgewiesen, dass eine GPU shaderseitig funktioniert oder die Modelle auf Desktop/Android fehlerfrei rendern.

- [ ] GLTFLoader für Avatar und Drache im Desktop-Browser mit echtem WebGL testen
- [ ] Idle/Walk/Run sowie Drag-/Touch-Kamera auf Android aufnehmen und prüfen
- [ ] Model-Load-Failure und Three.js-CDN-Ausfall sichtbar demonstrieren
- [ ] Stale GLB-Wechsel und Speicherallokation bei häufiger Auswahl profilieren
- [ ] Khronos glTF Validator pro GLB und keine schweren Warnungen
- [ ] Echte Quest, Loot, Save und Kollisionssystem getrennt implementieren
- [ ] Test und CI grün; bekannte Runner-Störung [#9](https://github.com/Pierreg99/NexoMMORPG/issues/9)

Der Offline-Prototyp unter `client/index.html` bleibt absichtlich erhalten und funktioniert ohne Three.js-CDN. Diese Demo ist **kein fertig spielbares MMORPG**.


## Full-/Mini-Pilot in Avatar-Auswahl (22.10.2026)

- Datenquelle zusätzlich zu `assets/models/catalog.json`: `data/character-pilot-models.json`.
- `http://localhost:8000/client/play-glb.html?avatar=nexus-scout-full-pilot` oder `?avatar=nexus-scout-mini-pilot`.
- Eigenständig modellierte GLB-Pilotfiguren mit 16 Joint-Hierarchien, Idle/Walk/Run; **nicht** als in Chrome/Android sichtbar geprüft deklariert.
- [Modellierung, Validator-Gates und Reproduzierbarkeit](NEXUS_SCOUT_PILOT.md).
