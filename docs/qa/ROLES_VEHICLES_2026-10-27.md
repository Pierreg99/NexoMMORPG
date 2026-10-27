# Gegnerrollen, Animationslogik, Fahrzeuge und Treffergefühl · 27.10.2026

Godot 4.6.3, GL Compatibility. Alle Bilder sind echte X11/OpenGL-Aufnahmen mit Mesa-Software-Rendering (`godot/tests/roles_capture.gd`). Es gibt keine Tablet-Aufnahme und keine Bildratenzusage.

[![Rudel, Bodenschlag, Heiler, Fahrzeugruf, Bordkanone, Fahrer, Schwebesprung](roles-2026-10-27/roles.jpg)](roles-2026-10-27/roles.jpg)

## Gegnerrollen

Die Daten stehen in `unreal/Content/Data/enemies.json`, das Verhalten in `godot/scripts/enemy_roles.gd`. Die Faktoren skalieren die Grundwerte der Region aus `worldscale.json`.

| Rolle | Körper | Verhalten | Gegenspiel |
|---|---|---|---|
| **Grunzer** | Regionsart | Läuft heran und schlägt nach Ansage zu (wie bisher). | Ausweichen, Parade |
| **Koloss** | Abyssal-Archon, ×2,3 Leben | Langsam. Bodenschlag nach 0,95 s auf einen roten Kreis von 3,3 m, danach 0,9 s Erholung. Steht Rückstoß. | Springen oder aus dem Kreis gehen, in der Erholung zuschlagen |
| **Hetzer** | Glutläufer oder Gezeitenläufer, klein und schnell | Umkreist den Reisenden auf 3,4 m, wechselt die Richtung, schnappt nach 0,32 s Ansage zu und springt zurück. | Auf die Ansage reagieren, ausweichen |
| **Funkenschütze** | Moorgeist | Hält 7–13 m Abstand, weicht zurück, umkreist. Lädt sichtbar und schießt Bolzen mit leichtem Vorhalt. | Seitschritt, Ausweichen, Blocken, Nahkampf |
| **Stürmer** | Hirsch, ×1,35 groß | Senkt das Geweih und zeigt eine rote Bahn, die erst nachgeführt wird und dann einrastet. Rennt mit 15 m/s. | Ausweichen: Dann ist er 1,8 s benommen und nimmt ×1,5 Schaden (gegen Hindernisse länger). |
| **Rufer** | Höllenwächter | Bleibt 8–14 m hinter dem Rudel. Heilt verwundete Verbündete im Umkreis von 10 m um 22 %, sonst schießt er langsame Bolzen. | Zuerst ausschalten |

**Zusammensetzung:**
- **Rund ums Lager:** Grunzer, Hetzer und Schütze, in späteren Regionen auch Stürmer.
- **Wildnis-Rudel:**

| Stufe | Rudel | Affix |
|---|---|---|
| 1 | Paare | – |
| 2 | Dreiergruppen wie Koloss, Schütze, Grunzer | 30 % |
| 3 | Koloss, Schütze, Rufer | 65 % |

- **Feindlager:** Der Hauptmann kämpft als Koloss mit Affix, die Wachen wechseln zwischen Grunzer und Schütze.
- **Erfahrung:** Wildnis-Rudel geben Erfahrung nach Rolle (Koloss ×2, Rufer ×1,6).

**Affixe** mit farbigem Bodenring und Namenszusatz:

| Affix | Wirkung |
|---|---|
| Gepanzert | −40 % Schaden |
| Flink | ×1,35 Tempo, häufiger Angriffe |
| Vampir | heilt 60 % des verursachten Schadens |
| Explosiv | explodiert 1,2 s nach dem Tod im Umkreis von 3,8 m, mit Warnkreis |

**Vielfalt:** Jede Kreatur hat eine eigene Größe (±10 %).

## Animationslogik

- **Drehen:** Gegner und Wächter drehen sich mit höchstens 7 rad/s, statt zu springen. Im Kampf schauen sie den Reisenden an.
- **Schrittlänge:** Die Wiedergaberate des Lauf-Clips folgt der tatsächlichen Geschwindigkeit, also gleiten keine Füße mehr. Prozedurale Tiere nutzen ihre berechnete Schrittlänge.
- **Angriffe und Treffer:** Angriffs- und Trefferclips laufen in normaler Geschwindigkeit und werden nicht von Laufclips abgeschnitten.
- **Rückstoß:** Treffer stoßen Gegner als abklingenden Impuls zurück. Starke Treffer heben leichte Gegner kurz an. Koloss, Wächter und Bosse bleiben stehen.
- **Tod und Rückkehr:** Gefallene liegen 4 s, versinken dann im Boden und verschwinden. Wer zurückkehrt, steigt in einem Schimmer auf.
- **Reiter im Sattel:** Der Sattel folgt jetzt den Wirbelknochen des Drachen. Vorher steckte der Reiter 0,6 m im Rücken.

[![Drachenflug: Reiter im Sattel](dragon-flight-2026-10-27/flight.jpg)](dragon-flight-2026-10-27/flight.jpg)

## Fahrzeuge

| Funktion | Bedienung | Wirkung |
|---|---|---|
| **Fahrzeug rufen** | `J`, Touch „Fahrzeug“ | Das zuletzt gefahrene (oder nächste) Auto fliegt von überall in der Region in 1,5 s heran und landet neben dem Reisenden. Abklingzeit 12 s. |
| **Sichtbarer Fahrer** | – | Der Reisende sitzt unter der Glaskuppel und neigt sich mit dem Auto. Er ist so skaliert, dass der Kopf unter dem Glas bleibt. |
| **Bordkanone** | Angriff | Zwei Pulskanonen feuern abwechselnd, mit 14° Zielhilfe und 9 Schaden × Stufe. Jeder Schuss bringt 8 % Hitze; bei 100 % ist die Kanone 2,2 s gesperrt. |
| **Schwebesprung** | Ausweichen | Schubstoß nach oben (7,5 m/s). Die Landung staucht das Auto mit Funken. |

## Treffergefühl

- **Hit-Stop:** Leichte Treffer frieren das Bild 35 ms ein, schwere 75 ms, Kills 90 ms, Paraden 120 ms und das Gravitationsbeben 100 ms. Gemessen wird in Echtzeit. Bei reduzierter Bewegung, ohne Kamerawackeln und in Tests ist es aus.
- **Brandspuren:** Jede Bodenexplosion ab 2 m Radius hinterlässt eine dem Hang angepasste Spur. Sie glüht kurz in der Farbe der Fähigkeit und verblasst nach 10 s. Höchstens 24 Spuren gibt es gleichzeitig.

## Prüfungen

- **Smoke-Test:** bestanden. Neu geprüft:
  - Rollen sind gemischt.
  - Der Schützenbolzen trifft.
  - Der Bodenschlag des Koloss trifft, ein Sprung weicht ihm aus.
  - Ein Stürmer, der verfehlt, ist benommen.
  - Der Rufer heilt.
  - Der Panzer-Affix wirkt.
  - Rückstoß und Anheben wirken, der Koloss bleibt stehen.
  - Gefallene versinken.
  - Brandspuren entstehen.
  - Ein Fahrzeug lässt sich rufen und landet.
  - Der Fahrer ist sichtbar.
  - Der Schwebesprung hebt das Auto.
  - Die Kanone trifft.
  - Das Aussteigen stellt den Reisenden wieder her.
- **`combat_test`:** 53 Prüfungen, bestanden.
- **`open_world_test`:** 760 Prüfungen, bestanden.

## Grenzen

- **Nur Godot:** Unreal und Unity lesen `enemies.json` noch nicht.
- **Fahrer-Modell:** Der Fahrer ist das Spielermodell in Sitzhaltung, ohne eigene Hände am Steuer.
- **Bewegung der Gegner:** Fernkämpfer haben keine Sichtlinienprüfung. Gegner weichen Hindernissen nicht gezielt aus.
- **Ungemessen:** Hit-Stop und Brandspuren auf dem Tablet.
