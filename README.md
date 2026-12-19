# DEFCON GAMBIT

Ein 3D-Kampfschach im Stil der Kalter-Krieg-Kommandozentralen: Jede geschlagene Figur wird als
kleine Kampfszene inszeniert. Gegner ist **HELIOS**, angetrieben von **Stockfish 19**.
Oder du spielst **online** gegen einen Freund, ohne Server, ohne VPN, nur mit einem Spielcode.

![Kampfszene](docs/screenshots/kampf-koenig.jpg)

## Download

| System | Datei | Starten |
|---|---|---|
| **Windows** (64 Bit) | [DEFCON-Gambit-Windows.zip](https://github.com/Currywurst/defcon-gambit/releases/latest/download/DEFCON-Gambit-Windows.zip) | Entpacken, `DEFCON Gambit.exe` doppelklicken |
| **macOS** (Apple Silicon und Intel) | [DEFCON-Gambit-Mac.zip](https://github.com/Currywurst/defcon-gambit/releases/latest/download/DEFCON-Gambit-Mac.zip) | Entpacken, `DEFCON Gambit` starten |
| **Linux** (x86-64) | [DEFCON-Gambit-Linux.tar.gz](https://github.com/Currywurst/defcon-gambit/releases/latest/download/DEFCON-Gambit-Linux.tar.gz) | Entpacken, `DEFCON Gambit.x86_64` starten |

Stockfish ist in allen Paketen schon enthalten, du musst nichts installieren.

**Beim ersten Start fragen Windows und macOS nach**, weil das Spiel nicht bei Microsoft bzw. Apple
registriert ist:

- **Windows:** Bei „Der Computer wurde durch Windows geschützt“ auf *Weitere Informationen* und
  dann *Trotzdem ausführen* klicken.
- **macOS:** Die App mit Rechtsklick → *Öffnen* starten. Klappt das nicht, unter
  *Systemeinstellungen → Datenschutz & Sicherheit* ganz unten *Dennoch öffnen* wählen.

## Funktionen

- **Spiel gegen HELIOS** mit einstellbarer Stärke (Elo 1320 bis volle Stockfish-Stärke)
- **Zu zweit** an einem Rechner
- **Online-Duell** gegen einen Freund an einem anderen Rechner, siehe unten
- **Kampfszenen** für alle sechs Figurenarten, mit Animationen, Effekten und Sounds
- **War Room** in 3D: Die Wandbildschirme zeigen live, was Stockfish rechnet
  (Suchtiefe, Hauptvariante, Bewertung, Verlauf, Partieprotokoll)
- **DEFCON-Anzeige**, die mit der Bewertung der Stellung steigt
- **Tipp-Taste** (H): Stockfish zeigt den besten Zug als leuchtenden Pfeil
- **Schachschule** mit 21 Lektionen, Erklärungen wahlweise für Kinder oder Erwachsene;
  geschaffte Lektionen werden abgehakt

| | |
|---|---|
| ![Dame greift an](docs/screenshots/kampf-dame.jpg) | ![Läufer greift an](docs/screenshots/kampf-laeufer.jpg) |
| ![Springer](docs/screenshots/kampf-springer.jpg) | ![Spielbrett](docs/screenshots/brett.jpg) |
| ![Stockfish-Suche an der Wand](docs/screenshots/wand-suche.jpg) | ![Hauptvariante an der Wand](docs/screenshots/wand-hauptvariante.jpg) |

## Online-Duell

1. Spieler A: **Menü → ONLINE → CODE ERZEUGEN**. Das Spiel zeigt einen Code wie `2HEZ-AXJY`.
2. A schickt den Code per SMS, WhatsApp oder Mail an Spieler B.
3. Spieler B: **Menü → ONLINE**, Code eingeben oder einfügen, **BEITRETEN**.
4. Die Partie startet bei beiden automatisch.

| | |
|---|---|
| ![Spielcode](docs/screenshots/online-code.jpg) | ![Sieg im Online-Duell](docs/screenshots/online-sieg.jpg) |

**Wie das ohne Server und ohne VPN funktioniert:** Beide Spiele verbinden sich *nach außen* mit
einem öffentlichen, kostenlosen MQTT-Relais (`broker.emqx.io`, als Ausweich `test.mosquitto.org`),
so wie ein Browser eine Webseite aufruft. Deshalb braucht es keine Portfreigaben oder
Router-Einstellungen. Der Code bestimmt einen gemeinsamen Kanal auf dem Relais, über den nur die
Schachzüge laufen. Jedes Spiel prüft die Züge des Gegners nach den Schachregeln. Bricht die
Verbindung ab, verbindet es sich neu und holt den Stand nach. Im Online-Duell sind Tipp und
Zugrücknahme abgeschaltet.

**Schachuhr online:** Die Zeitkontrolle legt fest, wer das Spiel erstellt (Einstellung
SCHACHUHR). Mit jedem Zug werden die Restzeiten mitgeschickt.

**Revanche:** Nach Partieende auf **REVANCHE (FARBEN TAUSCHEN)** klicken. Sobald beide zugestimmt
haben, startet die nächste Partie mit getauschten Farben – ohne neuen Code.

### Eigener MQTT-Server

Wer die öffentlichen Relais nicht nutzen möchte, trägt unter **EINSTELLUNGEN → ONLINE-SERVER →
EIGENER MQTT-SERVER** die Adresse eines eigenen Servers ein, z. B. eines Mosquitto im Heimnetz
oder auf einem gemieteten Server. Beide Spieler tragen denselben Server ein; Codes für einen
eigenen Server beginnen mit **X**. Mit **VERBINDUNG TESTEN** lässt sich die Einstellung prüfen.

| Adresse | Verbindung |
|---|---|
| `mqtt://host:1883` | Standard-MQTT über TCP (z. B. Mosquitto in der Grundeinstellung) |
| `mqtts://host:8883` | Standard-MQTT mit TLS-Verschlüsselung |
| `ws://host:8080/mqtt` | MQTT über WebSocket |
| `wss://host:8884/mqtt` | MQTT über WebSocket mit TLS |

Benutzername und Passwort sind optional. Das Passwort wird unverschlüsselt in den
Spieleinstellungen auf dem eigenen Rechner gespeichert.

## Einstellungen

![Einstellungen](docs/screenshots/einstellungen.jpg)

- **Ansicht:** 3D oder **2D von oben** (klassisches Brett, Kämpfe werden übersprungen).
  Umschalten jederzeit mit der Taste **V** oder dem Knopf **2D / 3D**.
- **Brett drehen:** Bei *Zwei Spieler* dreht sich das Brett zur Seite, die am Zug ist, oder bleibt stehen.
- **Kämpfe:** kinoreif, schnell oder aus.
- **Schachuhr:** ohne Uhr, Blitz 3+2, 5+3, Schnellschach 10+5 oder 15+10 (Minuten pro Spieler +
  Sekunden Zuschlag pro Zug). Gilt gegen HELIOS, zu zweit und online. Wer die Zeit überschreitet,
  verliert; kann der Gegner gar nicht mehr mattsetzen, ist es Remis.
- **Online-Server:** öffentliches Relais oder eigener MQTT-Server.
- **Grafik:** AUTO, HOCH, MITTEL oder NIEDRIG. Gerendert wird immer in voller Auflösung, auch im
  Retina-Vollbild. Schafft der Rechner die Bildwiederholrate des Bildschirms nicht, läuft das
  Spiel gleichmäßig mit 30 Bildern/s. AUTO verzichtet zusätzlich auf Spiegelungen bzw.
  Umgebungsverdeckung, bis die 30 sicher gehalten werden, und merkt sich das Ergebnis für den
  nächsten Start. (MacBook Pro M1, Retina-Vollbild: MITTEL mit 30 Bildern/s.)

### Updates

Beim Start fragt das Spiel bei GitHub nach dem neuesten Release. Gibt es eine neuere Version,
erscheint im Hauptmenü ein Hinweis mit dem Knopf HERUNTERLADEN, der die Release-Seite öffnet.
Dabei wird nur die öffentliche Release-Liste gelesen, es werden keine Daten übertragen.

### Schachuhr am Brett

Ist eine Schachuhr eingestellt, steht hinter dem Brett eine 3D-Turnieruhr („CHRONO-7“, in Blender
von GPT modelliert): Die Restzeiten laufen in den beiden Fenstern, das Lämpchen der Seite am Zug
leuchtet, und nach jedem Zug drückt die ziehende Seite ihre Taste.

![3D-Schachuhr hinter dem Brett](docs/screenshots/schachuhr-3d.jpg)

![2D-Brett mit Zugpfeil](docs/screenshots/brett-2d.jpg)

## Schachschule

| | |
|---|---|
| ![Schachschule](docs/screenshots/schachschule-menue.jpg) | ![Lektion mit Zugpfeil](docs/screenshots/schachschule-pfeil.jpg) |

- **Eröffnungen:** Italienisch, Spanisch, Damengambit, Londoner System, Sizilianisch,
  Französisch, Caro-Kann, Skandinavisch
- **Berühmte Fallen:** Schäfermatt, Narrenmatt, Seekadettenmatt, Elefantenfalle,
  Englund-Gambit-Falle, Blackburne-Falle, Arche-Noah-Falle
- **Taktik:** Grundreihenmatt, Damenmatt, Treppenmatt, Springergabel, Spieß, Bauerngabel

## Steuerung

| Eingabe | Wirkung |
|---|---|
| Linke Maus | Figur wählen und ziehen |
| Rechte Maus ziehen / zwei Finger wischen / Pfeiltasten | Kamera drehen |
| Mausrad / Pinch / + − | Zoom |
| Leertaste (halten) | Kampfszene beschleunigen |
| H | Tipp: bester Zug als Pfeil |
| V | 2D- / 3D-Ansicht |
| ⌫ | Zug zurück |
| ESC | Menü |
| F11 | Vollbild |
| M | Effekte an/aus |

## Aus dem Quelltext starten

Voraussetzungen: [Godot 4.7](https://godotengine.org/) und [Stockfish](https://stockfishchess.org/)
(Mac: `brew install godot stockfish`).

```bash
godot --path .
```

Aufbau:

- `scripts/main.gd`: Spielablauf, Kamera, HUD, Kampfszenen, Schachschule, Online-Menü
- `scripts/chess_logic.gd`: Schachregeln (per Perft-Test geprüft)
- `scripts/engine.gd`: Anbindung an Stockfish über UCI
- `scripts/net.gd`: Online-Duell über öffentliche MQTT-Relais
- `scripts/lessons.gd`: Inhalte der Schachschule
- `scripts/piece.gd`, `fx.gd`, `sfx.gd`: Figuren, Effekte, Sounds
- `assets/models/`: Figuren, Brett und War Room als glTF, in Blender modelliert
  (Quelldateien in `assets/blender/`)
- `tests/`: Perft-, Engine-, Lektions- und Online-Tests

```bash
godot --headless --path . --script tests/perft.gd
godot --headless --path . --script tests/lessons_test.gd
godot --headless --path . --script tests/net_test.gd
GAMES=300 godot --headless --path . --script tests/rules_vs_stockfish.gd
```

`rules_vs_stockfish.gd` spielt Zufallspartien und vergleicht in jeder Stellung die erlaubten
Züge mit Stockfish (zuletzt 67.830 Stellungen ohne Abweichung, inklusive Matt, Patt,
Rochade, en passant und Umwandlung).

## Lizenzen

Die Download-Pakete enthalten [Stockfish 19](https://github.com/official-stockfish/Stockfish/tree/sf_19),
lizenziert unter der GNU GPL v3 (Lizenztext im Ordner `stockfish`).
