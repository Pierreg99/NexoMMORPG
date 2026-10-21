# 🏗️ Architektur-Entwurf (ADR vor Implementierung erforderlich)

> **Vorgeschlagene** Architektur, nicht vorhandener Code.

```mermaid
flowchart TD
  UI["Browser UI / TypeScript"] --> RENDER["Three.js / GLB / Animations"]
  UI --> INPUT["Inputs / Predicted Movement"]
  INPUT <--> WS["WebSocket Transport"]
  WS --> AUTH["Auth / Session"]
  AUTH --> SIM["Authoritative World Simulation"]
  SIM --> RULES["Combat / Loot / Spawn Rules"]
  SIM --> DB[("PostgreSQL – future")]
  RULES --> DB
  SIM --> OBS["Metrics / Audit / Rate Limits"]
```

## Prioritäten

1. **P0: Web-first-Architektur per ADR bestätigen.** Alternativ Godot/Unity/Unreal bewerten anhand realer Performance, Team und Zielplattform.
2. **P1: rein lokaler Vertical Slice.** Keine Server-Abhängigkeit für die erste Demo.
3. **P2: Multiplayer testbar machen.** Eingaben über WebSocket, Simulation serverseitig, snapshots + reconciliation.
4. **P4: Persistenz.** atomare Transaktionen für Beute/Inventar, Backups, Migrationspfad.
5. **P5: Betrieb.** horizontale Instanzen erst nach Lastmessung; Interest Management und regionale Partitionierung prüfen.

## Netzwerk / Security Guardrails

- Server muss jede gameplay-relevante Aktion **authentifizieren, autorisieren und validieren**.
- WebSocket Handshake mit erlaubten `Origin`-Hosts, sicherer Sessionstrategie und TLS.
- Strikte Nachrichtenschemata und Größengrenzen; rate limits pro User/Session.
- Bewegungs-, Kampf-, Spawn- und Loot-Raten auf Server begrenzen.
- Reconnect / Retry idempotent gestalten; keine clientseitig bestätigten Inventaränderungen.
- Logs minimieren: keine Passwörter oder Tokens, Datenschutz und Löschbarkeit beachten.
- OWASP Referenz: https://cheatsheetseries.owasp.org/cheatsheets/WebSocket_Security_Cheat_Sheet.html

## Projektentscheidungen vor dem Coding

- `ADR-001`: Client-Engine: Three.js vs Godot vs Unity, Zielplattform und Asset-Support.
- `ADR-002`: Einheiten/Koordinatensystem, Physik-/Collision-Bibliothek.
- `ADR-003`: Client-Simulation und spätere Server-Autorität.
- `ADR-004`: Asset-Lizenzen, Herkunft und erlaubte Verteilung.
- `ADR-005`: Accountdaten, Datenschutz, Hostingkosten und Moderation.
