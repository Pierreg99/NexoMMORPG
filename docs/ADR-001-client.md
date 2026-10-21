# ADR-001 – First playable client

**Status:** Interim choice · 2026-10-22

## Problem

Das bestehende Projekt enthält Preproduction-Dokumente, aber noch keinen ausführbaren Spielclient. Ziel: heute etwas öffnen, bewegen und hinsichtlich Look & Feel beurteilen, ohne Build-/Dependency-Blocker.

## Interim choice

Eine einzige statische Datei `client/index.html` mit WebGL 2, Shadern, vereinfachten Mesh-Primitives, Orbit-Kamera und Skin-Palette. Keine externe Laufzeitbibliothek, damit der Browserclient direkt via `file://` oder einfachem HTTP-Server gestartet werden kann.

### Vorzüge

- Kein npm- oder Paket-Registry-Zugriff nötig.
- Testbarer First-Launch auf WebGL-2-Browsern.
- Einfache Weitergabe als statische Demo.
- Erste prüfbare UX-Daten zu Bewegung, Szene, Kamera und Skins.

### Nachteile / offene Entscheidungen

- **Keine** glTF/GLB-Ladefähigkeit oder skinned animation in dieser Iteration.
- Native-WebGL-Code ist schwerer langfristig wartbar als eine 3D-Engine.
- Keine Physik/Navigation, kein Multiplayer und keine Gameplay-Loop.
- Produktionsentscheidung zugunsten von **Three.js + TypeScript + Vite** sollte nach der Demo evaluiert und prototypisch gemessen werden. Bei Bedarf Godot, Unity oder Unreal mit Plattformzielen vergleichen.

## Gate

Die nächste Entscheidung erfolgt erst nach WebGL-Smoke-Test auf Desktop und Android, Prüfung der GLB-/Animation-Anforderungen sowie Budget- und Architekturvergleich. Die aktuelle Wahl stellt **keine endgültige Engine-Zusage** dar.
