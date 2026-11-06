# Validation Checklist

Prüfe jede Grok-Erweiterung anhand dieser Kriterien.

## Datenqualität

- [ ] Alle IDs sind eindeutig.
- [ ] Alle JSON-Dateien sind syntaktisch gültig.
- [ ] Alle Referenzen zeigen auf vorhandene oder explizit geplante Assets.
- [ ] Keine zirkulären Abhängigkeiten ohne Auflösungsreihenfolge.
- [ ] Keine Loot-Belohnung ohne Quelle.
- [ ] Keine Quest ohne Startpunkt, Ziel und Abschlussbedingung.

## Interaktionen

- [ ] Jede Interaktion hat Akteur, Ziel, Trigger, Bedingungen und Effekt.
- [ ] Jede Interaktion definiert einen Fehlerfall.
- [ ] Jede Interaktion nennt betroffene Clients.
- [ ] Keine Interaktion erfordert ein nicht vorhandenes Binär-Asset.

## Weltkonsistenz

- [ ] Jede Region hat Biom, Kreaturen, NPC, Loot und Reiseverbindung.
- [ ] Jede Kreatur hat Lebensraum und Verhalten.
- [ ] Jedes Item hat Herkunft und Verwendung.
- [ ] Jedes Portal hat Ziel, Rückkehr und sichere Ankunft.

## Engine-Kompatibilität

- [ ] Godot-kompatible Datenstrukturen.
- [ ] Web/MJS-kompatible Datenstrukturen.
- [ ] Unity-kompatible Datenstrukturen.
- [ ] Unreal-kompatible Datenstrukturen.
- [ ] Mobile-Profil berücksichtigt.

## Ehrlichkeit

- [ ] Keine erfundenen Build-Ergebnisse.
- [ ] Keine behaupteten APK-, Unity- oder Unreal-Tests.
- [ ] Nicht geprüfte Features sind als `unverified` markiert.
- [ ] Bestehende README-Angaben wurden nicht widersprüchlich verändert.
