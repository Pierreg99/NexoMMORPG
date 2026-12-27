# Grok Build Tasks

Priorisiere die Erweiterung in kleine, prüfbare Arbeitspakete.

## P0 — Fundament

1. Asset-Inventar aus vorhandenen Daten extrahieren.
2. Doppelte, verwaiste und unvollständige Referenzen identifizieren.
3. Beziehungsgraph für alle nativen Regionen vervollständigen.
4. Interaktionsmatrix für Spieler, NPC, Item, Kreatur und Portal erstellen.

**Akzeptanz:** Kein Asset ohne Verwendung, Quelle oder Abhängigkeit.

## P1 — Gameplay-Tiefe

1. Kreatur-Habitat- und Verhaltensregeln erweitern.
2. Rudel-, Flucht-, Jagd- und Aggro-Beziehungen definieren.
3. Loot-Tabellen für Gegner, Truhen, Bosse und Erkundungsobjekte ergänzen.
4. Händler-Angebote an regionale Materialien und Questfortschritt koppeln.

**Akzeptanz:** Jede Region hat eine vollständige Ökologie- und Loot-Kette.

## P2 — Quest und Fortschritt

1. Regionsquestketten mit Voraussetzungen und Belohnungen definieren.
2. Essenz-, Item- und Freischaltbelohnungen dokumentieren.
3. Boss- und Endworld-Freischaltungen an klare Questbedingungen binden.
4. Journalziele, Marker und Abschlussbedingungen spezifizieren.

**Akzeptanz:** Jede Quest ist ohne Rätselraten abschließbar und journal-kompatibel.

## P3 — Fahrzeuge und Drachen

1. Mount-, Rufen-, Besteigen- und Verlassen-Interaktionen vereinheitlichen.
2. Drachen-, Fahrzeug- und Flugzeug-Interaktionen in dieselbe Matrix integrieren.
3. Cooldown-, Schadens- und Rückkehrregeln definieren.
4. Sichere Spawn- und Despawn-Zonen ergänzen.

**Akzeptanz:** Kein Fahrzeug oder Reittier ohne vollständige Nutzungs- und Fehlerkette.

## P4 — Client-Kompatibilität

1. Daten so strukturieren, dass Godot, MJS/Web, Unity und Unreal dieselben Beziehungen lesen können.
2. Client-spezifische Einschränkungen getrennt markieren.
3. Mobile-Reduktionen für Partikel, LOD, Kollision und Interaktionsdichte definieren.
4. Migrationsstatus ehrlich als `verified` oder `unverified` kennzeichnen.

**Akzeptanz:** Keine Behauptung eines Tests, der nicht tatsächlich ausgeführt wurde.
