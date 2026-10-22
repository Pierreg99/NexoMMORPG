# 🐉 Auralis GLB-Solo-Slice

**Pfad:** `client/play-glb.html` · **Stand:** Gameplay-Logik im Repository, Browser-/Android-Abnahme noch offen.

## Starten

```bash
cd NexoMMORPG
python3 -m http.server 8000
# http://localhost:8000/client/play-glb.html
```

Three.js 0.169.0 sowie GLTFLoader und OrbitControls werden über jsDelivr geladen. Für Module und GLB-Dateien ist ein lokaler HTTP-Server erforderlich; `file://` reicht nicht.

## Steuerung und Inhalt

- Avatar und Drache aus dem Katalog auswählen; die zwei Nexus-Scout-Piloten stehen ebenfalls zur Auswahl.
- WASD/Pfeiltasten bewegen, Shift sprintet, Maus/Touch steuert die Orbit-Kamera.
- Spielerbewegung stoppt an den Weltgrenzen und gleitet an Baumstämmen entlang. Die Baumpositionen stammen aus derselben Logikquelle wie die sichtbare Szene.
- E in Drachenreichweite startet **Erster Kontakt**.
- Drei sichtbare Nexus-Splitter mit E aufnehmen und zum Drachen zurückkehren.
- Abschluss gewährt einmalig 25 Nexus-Essenz.
- Quest, Splitter, Belohnung und Position werden unter `nexo-auralis-solo-v1` in `localStorage` gespeichert. **Fortschritt zurücksetzen** löscht den lokalen Spielstand und startet die Quest neu.

Die Spielregeln liegen renderer-unabhängig in [`client/logic/auralisSlice.mjs`](../client/logic/auralisSlice.mjs); der [Logik-Überblick](../client/logic/README.md) beschreibt Zustände und Datenformat.

## Status und Grenzen

Die Quest und der lokale Speicher laufen im Client. Sie sind für einen Offline-Solo-Prototyp gedacht und bieten keine Serverautorität oder Schutz vor manipulierten Speicherständen. Kampf, Fähigkeiten, Multiplayer und Account-Synchronisierung sind nicht enthalten.

Die Quelllogik und UI sind implementiert, aber es gibt noch keine bestätigte Laufzeitabnahme für Kollision, Questfortschritt, Speichern nach Reload, GLB-Animation oder Mobilgeräte.

## Offene QA-Gates

- [ ] Desktop-Browser: GLTFLoader für Avatar und Drache mit echtem WebGL prüfen.
- [ ] Bewegung gegen Baumstämme und Weltgrenzen prüfen.
- [ ] Queststart, alle drei Splitter, einmalige Belohnung, Reload und Reset durchspielen.
- [ ] Idle/Walk/Run sowie Drag-/Touch-Kamera auf Android prüfen.
- [ ] Model-Load-Failure und Three.js-CDN-Ausfall sichtbar demonstrieren.
- [ ] Häufigen Avatar-/Drachenwechsel und Ressourcenverbrauch profilieren.
- [ ] Khronos glTF Validator für die Pilotmodelle ausführen.
- [ ] CI-Checks wiederherstellen; bekannte Runner-Störung [#9](https://github.com/Pierreg99/NexoMMORPG/issues/9).

Die Strukturprüfung lässt sich mit `node --test scripts/test-glb-playground.mjs` starten. Sie ersetzt keine Browser-, GPU- oder Android-Abnahme.

Der Offline-Prototyp unter `client/index.html` bleibt ohne Three.js-CDN verfügbar. Der GLB-Solo-Slice ist **kein fertig spielbares MMORPG**.
