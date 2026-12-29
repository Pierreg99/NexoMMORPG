# Touch-Layouts für NEXO 0.3.3

**Tippe die goldenen Pfeile an**, um zwischen **Reise** und **Kampf** zu wechseln. **Halte sie 0,65 Sekunden gedrückt**, um das aktive Layout anzupassen. Auf dem PC und auf Android findest du den Editor auch unter **Menü → Steuerung → Touch → Touch-Tasten anpassen**.

![Touch-Menü mit Vorschau der aktuellen Belegung](touch/controls.jpg)

## Deinen Spielstil einrichten

1. Wähle **Reise** oder **Kampf**. Reise zeigt die Rufe für Drache, Gleiter und Flieger. Kampf schafft Platz für größere Angriffstasten. Beide Belegungen lassen sich unabhängig ändern.
2. Tippe auf eine Taste oder wähle ihren Namen links oben. Ziehe sie auf eine freie Stelle. Ziehe sie auf eine andere Aktion, um Position und Größe zu tauschen. Die Pfeiltasten im Editor verschieben die Auswahl in kleinen Schritten. Der Stick bleibt auf der Bewegungsseite.
3. **−** und **+** ändern die Größe. Die allgemeine Größenoption vergrößert eine Taste nur so weit, wie der Platz erlaubt. Rot markierte Positionen sind gesperrt. Beim Loslassen springt die Taste zurück. Durchgestrichene Tasten sind ausgeblendet und behalten ihren Platz.
4. Über **Ausblenden** entfernst du seltene Aktionen. **Namen** schaltet die Beschriftung um. Angriff, Sprung, Aktion, Stick und Layoutwechsel bleiben erreichbar. Die mittlere Schaltfläche zeigt, ob die vier Overdrive-Fähigkeiten beim Spielen ausgeklappt sind.
5. Mit **Rückgängig** kannst du bis zu 24 Änderungen zurücknehmen. **Standard** oben setzt das ausgewählte Layout zurück. **Speichern** übernimmt beide Layouts und aktiviert das zuletzt angezeigte. **Abbrechen**, Esc oder B verwirft den Entwurf.

![Kampf mit größerem Angriff, Tausch- und Größenwerkzeugen und frei belegtem Slot 3](touch/binding.jpg)

## Fähigkeiten wählen

Wähle **Wirken** oder einen der vier nummerierten Plätze und öffne **Fähigkeit wählen**. Die neun Karten zeigen Wirkung und Abklingzeit für deinen Helden. Bei Flächeneffekten steht der Radius dabei. Das Häkchen markiert die aktuelle Auswahl.

![Die neun Fähigkeiten im Spiel mit Abklingzeit und Wirkung](touch/spells.jpg)

Zum Beispiel kannst du in **Reise** den Schattenschritt für schnelle Wege behalten und in **Kampf** auf derselben Taste **Quantum Echo** auslösen. **Standard** im Fähigkeitenfenster verknüpft die Taste wieder mit der normalen Belegung. Die goldene Raute markiert deine Klassenfähigkeit. Sie folgt deiner Heldenklasse. Die Belegung von Tastatur und Controller bleibt unabhängig. Dieselbe Fähigkeit hat auf allen Tasten und in beiden Layouts eine gemeinsame Abklingzeit.

## Unterwegs

![Reise mit Dauerlauf, Rufen für die Fortbewegung und eingeklappter Overdrive-Leiste](touch/travel.jpg)

- Tippe **Laufen** an und drehe die Kamera, um die Richtung zu ändern. Tippe **Stopp** an oder bewege den Stick, um wieder selbst zu steuern. Auch Schaden, Kampfaktionen, Layoutwechsel und das Öffnen des Menüs beenden den Dauerlauf.
- Tippe einen sichtbaren Wächter oder eine Patrouille in der freien Kamerafläche innerhalb von 16 Metern an. Die Lebensleiste zeigt dein Ziel. Ein weiterer Tipp löst die Erfassung. Unter **Steuerung → Touch** kannst du die Tippauswahl abschalten.
- Die goldenen Pfeile reagieren auf Antippen und Halten. Ziehe den Finger vor dem Umschalten von den Pfeilen weg, um abzubrechen.
- Tippe den Overdrive-Ring an, um die vier Spezialfähigkeiten aus- und einzuklappen. Das Nexus-Auge bleibt separat erreichbar.

## Im Kampf und in der Luft

![Echokonter, aufgeladener Angriff, vier Heilgegenstände und laufende Abklingzeit](touch/combat.jpg)

- Tippe **Angriff** für leichte Schläge an oder halte ihn für einen schweren Schlag. Der Ring zeigt die Ladung. Ziehe den Finger vor dem Auslösen deutlich von der Taste weg, um abzubrechen. Nach einer Parade oder einer präzisen Rolle zeigt **Echo** das Zeitfenster für den Konter.
- Die Zahl an der Flasche zählt Tränke und Nahrung. Beim Heilen verbrauchst du zuerst einen Trank. Auf Fähigkeitstasten zeigen Ring und Sekunden die verbleibende Wartezeit.
- Tippe für einen Doppelsprung in der Luft erneut auf **Sprung**. Halte beim Fallen zum Gleiten. Die Rolle löst in der Luft einen Sprint aus.
- Mit Nexus-Flügeln wird **Block** zu **Sinken**. Auch im Flugzeug, im Gleiter und auf dem Drachen bleiben die zum Steuern und Absteigen nötigen Aktionen sichtbar. Zu Fuß kehrt deine Belegung zurück.

![Linkshändige Steuerung mit großem HUD und simulierten seitlichen Displayausschnitten](touch/left.jpg)

## Prüfung

Grundlage ist der Echo-Stand `1ca1eb0`. Die Android-Entwicklungsversion trägt den Namen `0.3.3-touch` und den Versionscode `330`. Das Spiel speichert lokal. Der Editor greift auf dieselben Fähigkeiten und Kampfdaten wie die anderen Eingabegeräte zu. Es gibt keine Online-Synchronisierung der Belegungen.

Nach der [Einrichtung von Godot 4.6.3](../../godot/README.md) lassen sich die Prüfungen im Projektstamm wiederholen.

```bash
godot --headless --path godot --script res://tests/touch_test.gd
godot --headless --path godot --script res://tests/settings_test.gd
godot --headless --path godot --script res://tests/combat_test.gd
godot --headless --path godot -- --smoke-test --smoke-report="$PWD/build/godot/runtime-smoke.json"
godot --path godot --audio-driver Dummy --resolution 1280x720 --fixed-fps 60 --script res://tests/touch_capture.gd -- --out="$PWD/build/touch-views"
```

Die lokale Prüfung bestand 161 Touch-Prüfungen, 60 Einstellungsprüfungen, 53 Kampfprüfungen und einen Lauf durch alle 24 Welten mit 46 importierten Modellen. Die GitHub-Prüfung für Godot führt den Touch-Test bei Änderungen am Client erneut aus.

Der Touch-Test verwendet eine eigene Speicherdatei. Er prüft unter anderem die Trefferflächen bei verschiedenen Seitenverhältnissen, Links- und Rechtshandbetrieb, gleichzeitige Finger, kurze Eingaben, Sichtlinien, Zielwechsel, Bewegung, den Editor mit Maus und Gamepad, Änderungen zwischen zwei Physikschritten und die Wiederherstellung fehlerhafter Profile. Die Menübilder stammen aus Godot mit Mesa llvmpipe bei 1280 × 720 und simulierten Eingaben. Die gezeigten Kampfzustände sind für wiederholbare Aufnahmen gesetzt.

**Noch am Gerät zu prüfen** sind Bedienkomfort, reale Mehrfingergesten, Vibration, Bildrate und thermisches Verhalten. Auf Android zuerst den Stick halten, mit einem zweiten Finger die Kamera drehen und mit einem dritten Finger angreifen. Die App bei gedrückter Taste in den Hintergrund schicken. Nach der Rückkehr darf kein Angriff ausgelöst werden. Anschließend beide Belegungen speichern und nach einem Neustart kontrollieren. Auf einem Touch-PC zwischen Touch, Tastatur und XInput wechseln.

Bei Problemen mit der Belegung kannst du das betroffene Layout im Editor auf **Standard** setzen und speichern. Ältere Spielstände erhalten automatisch beide Ausgangslayouts. Sichere vor einer Rückkehr zu einer älteren Spielversion den lokalen Spielstand. Frühere Clients können beim Speichern die neuen Layoutdaten verwerfen.
