# DEFCON GAMBIT

Ein 3D-Kampfschach im Stil der Kalter-Krieg-Kommandozentralen: Jede geschlagene Figur wird als
kleine Kampfszene inszeniert. Gegner ist **HELIOS**, angetrieben von **Stockfish 19**.
Oder du spielst **online** gegen einen Freund, ohne Server, ohne VPN, nur mit einem Spielcode.

![Kampfszene](docs/screenshots/kampf-koenig.jpg)

## Neu in Version 2.0

- **Kampagne gegen HELIOS:** 10 Missionen von DEFCON 5 bis DEFCON 1
- **Rätsel des Tages** und Rätsel-Training mit 164 von Stockfish geprüften Aufgaben
- **Partie-Analyse:** Bewertungskurve, Patzer und der bessere Zug, Zug für Zug auf dem Brett
- **Profil** mit geschätzter Elo, Statistik und 18 Erfolgen
- **Speichern und Fortsetzen**, **PGN-Export**
- **Online-Lobby** (offene Spiele ohne Code) und **Emotes** im Online-Duell
- **Neue Animationen:** Der König bricht beim Matt zusammen, der Bauer verwandelt sich,
  König und Turm rochieren gemeinsam
- **Stil VEKTOR 1983:** leuchtendes Drahtgitter wie auf einem alten Radarschirm
- **Update mit einem Klick** direkt aus dem Hauptmenü

## Neu in Version 2.1

- **Grafik-Politur:** Farbstimmung, Glas-Brett mit Leuchtfugen, Randlicht in der Teamfarbe und
  Kontaktschatten für alle Figuren
- **Kino-Kamera in den Kampfszenen:** Kamerafahrt, Zeitlupe beim Treffer, Brandspuren auf dem
  Brett, die nach einigen Zügen verblassen; auf HOCH zusätzlich Tiefenunschärfe
- **Ruhe beim Nachdenken:** Korn und Scanlines laufen nur während der Kämpfe; alles abschaltbar
  unter EINSTELLUNGEN → FILMLOOK
- **Die Computerstimme von HELIOS ist entfallen.** HELIOS kommentiert weiter als Text.
- Weiterhin mindestens 30 Bilder/s im Retina-Vollbild auf einem MacBook Pro M1 (MITTEL)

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

## Alles auf einen Blick

| Funktion | Kurz |
|---|---|
| [Hauptmenü](#hauptmenü) | Gegner, Seite, Stärke, Fortsetzen |
| [Spielen in 3D](#spielen-in-3d) | Figur wählen, erlaubte Felder, Tipp-Pfeil |
| [Kampfszenen](#kampfszenen) | jede geschlagene Figur als kleine Schlacht |
| [War Room](#war-room) | Stockfish rechnet live an den Wänden |
| [2D-Modus](#2d-modus) | klassisches Brett von oben |
| [Schachuhr](#schachuhr) | 3D-Turnieruhr hinter dem Brett |
| [Kampagne](#kampagne-gegen-helios) | 10 Missionen gegen HELIOS |
| [Rätsel des Tages](#rätsel-des-tages) | tägliches Rätsel und Training |
| [Partie-Analyse](#partie-analyse) | Fehler, Kurve, bessere Züge |
| [Profil und Erfolge](#profil-und-erfolge) | Elo-Schätzung, Statistik, 18 Erfolge |
| [Neue Animationen](#neue-animationen) | Matt, Umwandlung, Rochade |
| [Stil VEKTOR 1983](#stil-vektor-1983) | Drahtgitter-Look |
| [Schachschule](#schachschule) | 21 Lektionen mit Abhaken |
| [Online-Duell](#online-duell) | Lobby, Code, Emotes, Revanche |
| [Einstellungen](#einstellungen) | Grafik, Stil, Filmlook, Uhr, Server |
| [Updates](#updates) | Update mit einem Klick |

Außerdem: **automatisches Speichern** (FORTSETZEN im Menü, auch nach einem Neustart),
**PGN-Export** in die Zwischenablage und nach `Dokumente/DEFCON Gambit/` (lesbar in Lichess,
ChessBase usw.).

## Hauptmenü

![Hauptmenü: Gegner HELIOS oder zwei Spieler, Seite, Spielstärke (Elo 1320 bis volle Stockfish-Stärke), Kampfszenen. FORTSETZEN · ZUG 6 setzt die gespeicherte Partie fort.](docs/screenshots/hauptmenue.jpg)
*Hauptmenü: Gegner HELIOS oder zwei Spieler, Seite, Spielstärke (Elo 1320 bis volle Stockfish-Stärke), Kampfszenen. FORTSETZEN · ZUG 6 setzt die gespeicherte Partie fort.*

## Spielen in 3D

| Figur gewählt: Die erlaubten Felder leuchten | Tipp (Taste H): Stockfish zeigt den besten Zug als Pfeil |
|---|---|
| ![Figur gewählt: Die erlaubten Felder leuchten](docs/screenshots/zug-auswahl.jpg) | ![Tipp (Taste H): Stockfish zeigt den besten Zug als Pfeil](docs/screenshots/tipp-pfeil.jpg) |

Rechts steht das Lagebild: Gegner, **DEFCON-Anzeige** (steigt mit der Bewertung der Stellung),
Bewertungsbalken, HELIOS-Kommentare, Zugliste und geschlagenes Material.

![Fortgesetzte Partie: Stellung, Zugliste und Uhren sind wiederhergestellt](docs/screenshots/fortsetzen.jpg)
*Fortgesetzte Partie: Stellung, Zugliste und Uhren sind wiederhergestellt*

## Kampfszenen

Jede geschlagene Figur wird als kleine Kampfszene inszeniert, mit eigenen Animationen, Effekten
und Sounds für alle sechs Figurenarten. Mit der Leertaste lässt sich eine Szene beschleunigen.
Die Kamera fährt dabei langsam auf das Geschehen zu, beim Treffer gibt es einen Moment Zeitlupe,
und auf dem Feld bleibt eine glühende Brandspur zurück, die nach einigen Zügen verblasst.

| König | Dame wirft ihre Lichtkugeln |
|---|---|
| ![König](docs/screenshots/kampf-koenig.jpg) | ![Dame wirft ihre Lichtkugeln](docs/screenshots/kampf-dame.jpg) |

| Läufer | Springer |
|---|---|
| ![Läufer](docs/screenshots/kampf-laeufer.jpg) | ![Springer](docs/screenshots/kampf-springer.jpg) |

| Turm | Bauer |
|---|---|
| ![Turm](docs/screenshots/kampf-turm.jpg) | ![Bauer](docs/screenshots/kampf-bauer.jpg) |

## War Room

Zoomt man heraus, sieht man die Kommandozentrale. Die Wandbildschirme zeigen live, was
Stockfish rechnet: Suchtiefe, Hauptvariante, Bewertung, Verlauf und Partieprotokoll.

| Wand: Stockfish-Suche | Wand: Hauptvariante |
|---|---|
| ![Wand: Stockfish-Suche](docs/screenshots/wand-suche.jpg) | ![Wand: Hauptvariante](docs/screenshots/wand-hauptvariante.jpg) |

## 2D-Modus

Unter **EINSTELLUNGEN → ANSICHT → 2D VON OBEN**, mit der Taste **V** oder dem Knopf **2D / 3D**
wechselt das Spiel jederzeit auf ein klassisches Brett von oben. Kampfszenen werden dann
übersprungen; Tipp-Pfeil, Lektionen und Analyse funktionieren genauso.

| 2D-Brett mit erlaubten Feldern | 2D-Brett mit Zugpfeil |
|---|---|
| ![2D-Brett mit erlaubten Feldern](docs/screenshots/brett-2d.jpg) | ![2D-Brett mit Zugpfeil](docs/screenshots/brett-2d-pfeil.jpg) |

## Schachuhr

Ist eine Schachuhr eingestellt, steht hinter dem Brett eine 3D-Turnieruhr („CHRONO-7“, in Blender
von GPT modelliert): Die Restzeiten laufen in den beiden Fenstern, das Lämpchen der Seite am Zug
leuchtet, und nach jedem Zug drückt die ziehende Seite ihre Taste.

![3D-Schachuhr hinter dem Brett](docs/screenshots/schachuhr-3d.jpg)
*3D-Schachuhr hinter dem Brett*

## Kampagne gegen HELIOS

Zehn Missionen mit wachsender Schwierigkeit. Jede Stufe senkt die DEFCON-Anzeige, HELIOS wird
stärker und stellt neue Aufgaben: gewinnen, mit Turm mattsetzen, als Schwarz bestehen,
unter Zeitdruck, 30 Züge eine Festung halten, eine Gewinnstellung verwerten, Matt in drei,
Bauernendspiel und zum Schluss die Entscheidungspartie mit Uhr. Eine geschaffte Mission
schaltet die nächste frei.

| Missionsliste: jede geschaffte Mission schaltet die nächste frei | Briefing vor der Mission |
|---|---|
| ![Missionsliste: jede geschaffte Mission schaltet die nächste frei](docs/screenshots/kampagne.jpg) | ![Briefing vor der Mission](docs/screenshots/kampagne-briefing.jpg) |

| Mission läuft: HELIOS nennt die Aufgabe | MISSION ERFÜLLT |
|---|---|
| ![Mission läuft: HELIOS nennt die Aufgabe](docs/screenshots/kampagne-mission.jpg) | ![MISSION ERFÜLLT](docs/screenshots/mission-erfuellt.jpg) |


## Rätsel des Tages

Jeden Tag ein neues Rätsel (für alle Spieler dasselbe), dazu beliebig viele Trainingsrätsel:
Matt in 1, 2 oder 3 Zügen oder „gewinne Material“. Alle 164 Rätsel wurden aus
Stockfish-Partien erzeugt und haben genau eine Lösung. Das Spiel zählt deine Serie:
Wer täglich löst, schaltet Erfolge frei.

![Rätsel-Menü: Rätsel des Tages, Training, Serie](docs/screenshots/raetsel-menue.jpg)
*Rätsel-Menü: Rätsel des Tages, Training, Serie*

| Rätsel im Spiel: Aufgabe oben, ZEIGEN hilft weiter | Rätsel gelöst |
|---|---|
| ![Rätsel im Spiel: Aufgabe oben, ZEIGEN hilft weiter](docs/screenshots/raetsel-spiel.jpg) | ![Rätsel gelöst](docs/screenshots/raetsel-geloest.jpg) |


## Partie-Analyse

Nach jeder Partie: **ANALYSE**. Stockfish bewertet alle Stellungen und zeigt:

- Patzer, Fehler und Ungenauigkeiten je Seite
- die Bewertungskurve; ein Klick darauf springt zu dieser Stellung
- für jeden Fehler den besseren Zug, als grüner Pfeil auf dem Brett
- mit ◀ ZUG ▶ lässt sich die Partie Zug für Zug nachspielen

| Analyse: Fehler je Seite, Bewertungskurve, Fehlerliste | Nachspielen: grüner Pfeil zeigt den besseren Zug |
|---|---|
| ![Analyse: Fehler je Seite, Bewertungskurve, Fehlerliste](docs/screenshots/analyse.jpg) | ![Nachspielen: grüner Pfeil zeigt den besseren Zug](docs/screenshots/analyse-zug.jpg) |


## Profil und Erfolge

Das Profil schätzt deine Elo aus den Partien gegen HELIOS, zeigt Siege, Remis und Niederlagen
je Spielstärke, deine Rätsel-Serie und den Fortschritt der Kampagne. Dazu kommen 18 Erfolge,
z. B. *Blitzkrieg* (Sieg in höchstens 25 Zügen), *Fußvolk* (Matt mit einem Bauern),
*Im Vorbeigehen* (en passant schlagen) oder *Unmöglich* (HELIOS mit voller Stärke besiegen).

![Profil mit Elo-Schätzung, Statistik nach Spielstärke und Erfolgen](docs/screenshots/profil.jpg)
*Profil mit Elo-Schätzung, Statistik nach Spielstärke und Erfolgen*


## Neue Animationen

Beim Matt fällt der König in sich zusammen und lässt sein Schwert fallen. Ein Bauer, der die
letzte Reihe erreicht, verwandelt sich mit einer eigenen Animation. Bei der Rochade zieht der
Turm gleichzeitig mit dem König. (Modelliert und animiert in Blender durch GPT.)

![Matt: Der König bricht zusammen (Einzelbilder aus Blender)](docs/screenshots/anim-matt.jpg)
*Matt: Der König bricht zusammen (Einzelbilder aus Blender)*

![Umwandlung des Bauern (Einzelbilder aus Blender)](docs/screenshots/anim-umwandlung.jpg)
*Umwandlung des Bauern (Einzelbilder aus Blender)*


## Stil VEKTOR 1983

Unter **EINSTELLUNGEN → STIL** lässt sich das ganze Spiel auf leuchtende Drahtgitter-Grafik
umstellen: Weiß in Grün, Schwarz in Bernstein, das Brett als Radarraster.

![Stil VEKTOR 1983](docs/screenshots/vektor-1983.jpg)
*Stil VEKTOR 1983*


## Online-Duell

**Mit der Lobby:** Menü → ONLINE → **ÖFFENTLICHE SPIELE (LOBBY)**. Dort stehen die offenen Spiele
anderer Spieler mit Name, Farbe und Uhr. Ein Klick auf BEITRETEN genügt. Mit
**EIGENES SPIEL ERÖFFNEN** erscheint das eigene Spiel in der Lobby.

![Lobby mit offenen Spielen](docs/screenshots/lobby.jpg)
*Lobby mit offenen Spielen*


**Mit einem Freund per Code:**

1. Spieler A: **Menü → ONLINE → SPIEL ERÖFFNEN**. Das Spiel zeigt einen Code wie `2HEZ-AXJY`.
   Soll das Spiel nicht in der Lobby erscheinen, vorher **IN LOBBY ZEIGEN** abschalten.
2. A schickt den Code per SMS, WhatsApp oder Mail an Spieler B.
3. Spieler B: **Menü → ONLINE**, Code eingeben oder einfügen, **BEITRETEN**.
4. Die Partie startet bei beiden automatisch.

**Emotes:** Während der Partie stehen unten links Knöpfe wie GUTER ZUG, WOW!, UPS …,
BEEIL DICH und GG. Der Gegner sieht sie sofort als Einblendung oben.

![Emote-Leiste unten links, Einblendung „GEGNER: GUTER ZUG“ oben](docs/screenshots/emotes.jpg)
*Emote-Leiste unten links, Einblendung „GEGNER: GUTER ZUG“ oben*


Der Spielername lässt sich im ONLINE-Menü unter DEIN NAME ändern. Mehr wird nicht übertragen.

| Spielcode zum Weitergeben | Sieg im Online-Duell mit REVANCHE |
|---|---|
| ![Spielcode zum Weitergeben](docs/screenshots/online-code.jpg) | ![Sieg im Online-Duell mit REVANCHE](docs/screenshots/online-sieg.jpg) |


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
*Einstellungen*


- **Ansicht:** 3D oder **2D von oben** (klassisches Brett, Kämpfe werden übersprungen).
  Umschalten jederzeit mit der Taste **V** oder dem Knopf **2D / 3D**.
- **Brett drehen:** Bei *Zwei Spieler* dreht sich das Brett zur Seite, die am Zug ist, oder bleibt stehen.
- **Kämpfe:** kinoreif, schnell oder aus.
- **Schachuhr:** ohne Uhr, Blitz 3+2, 5+3, Schnellschach 10+5 oder 15+10 (Minuten pro Spieler +
  Sekunden Zuschlag pro Zug). Gilt gegen HELIOS, zu zweit und online. Wer die Zeit überschreitet,
  verliert; kann der Gegner gar nicht mehr mattsetzen, ist es Remis.
- **Online-Server:** öffentliches Relais oder eigener MQTT-Server.
- **Stil:** STANDARD oder VEKTOR 1983.
- **Filmlook:** Farbstimmung und leichte Vignette; Korn, Scanlines und Zeitlupe nur in den
  Kampfszenen, damit beim Nachdenken nichts ablenkt. Abschaltbar.
- **Grafik:** AUTO, HOCH, MITTEL oder NIEDRIG. Gerendert wird immer in voller Auflösung, auch im
  Retina-Vollbild. Schafft der Rechner die Bildwiederholrate des Bildschirms nicht, läuft das
  Spiel gleichmäßig mit 30 Bildern/s. AUTO verzichtet zusätzlich auf Spiegelungen bzw.
  Umgebungsverdeckung, bis die 30 sicher gehalten werden, und merkt sich das Ergebnis für den
  nächsten Start. (MacBook Pro M1, Retina-Vollbild: MITTEL mit 30 Bildern/s.)

### Updates

Beim Start fragt das Spiel bei GitHub nach dem neuesten Release. Gibt es eine neuere Version,
erscheint im Hauptmenü ein Hinweis mit dem Knopf **JETZT AKTUALISIEREN**: Das Spiel lädt das
passende Paket für Windows, macOS oder Linux, ersetzt sich selbst und startet neu.
Spielstand, Profil und Einstellungen bleiben erhalten. Alternativ öffnet RELEASE-SEITE die
Download-Seite. Dabei wird nur die öffentliche Release-Liste gelesen, es werden keine Daten
übertragen.

![Update-Hinweis im Hauptmenü](docs/screenshots/update-hinweis.jpg)
*Update-Hinweis im Hauptmenü*


## Schachschule

| Schachschule: geschaffte Lektionen sind abgehakt | Lektion mit Zugpfeil |
|---|---|
| ![Schachschule: geschaffte Lektionen sind abgehakt](docs/screenshots/schachschule-menue.jpg) | ![Lektion mit Zugpfeil](docs/screenshots/schachschule-pfeil.jpg) |

![Falscher Zug: HELIOS erklärt, warum](docs/screenshots/schachschule-fehler.jpg)
*Falscher Zug: HELIOS erklärt, warum*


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
- `scripts/net.gd`: Online-Duell und Lobby über öffentliche MQTT-Relais
- `scripts/meta.gd`: Speichern, PGN, Profil, Erfolge, Rätsel und Kampagne
- `scripts/analysis.gd`: Partie-Analyse mit eigenem Stockfish-Prozess
- `assets/puzzles.json`: Rätsel, erzeugt mit `tools/gen_puzzles.gd` und `tools/merge_puzzles.py`
- `scripts/lessons.gd`: Inhalte der Schachschule
- `scripts/piece.gd`, `fx.gd`, `sfx.gd`: Figuren, Effekte, Sounds
- `assets/models/`: Figuren, Brett und War Room als glTF, in Blender modelliert
  (Quelldateien in `assets/blender/`)
- `tests/`: Perft-, Engine-, Lektions-, Online- und Lobby-Tests

```bash
godot --headless --path . --script tests/perft.gd
godot --headless --path . --script tests/lessons_test.gd
godot --headless --path . --script tests/net_test.gd
godot --headless --path . --script tests/lobby_test.gd
godot --path . -- --featuretest   # Kampagne, Rätsel, Speichern, PGN, Analyse
GAMES=300 godot --headless --path . --script tests/rules_vs_stockfish.gd
```

`rules_vs_stockfish.gd` spielt Zufallspartien und vergleicht in jeder Stellung die erlaubten
Züge mit Stockfish (zuletzt 67.830 Stellungen ohne Abweichung, inklusive Matt, Patt,
Rochade, en passant und Umwandlung).

## Lizenzen

Die Download-Pakete enthalten [Stockfish 19](https://github.com/official-stockfish/Stockfish/tree/sf_19),
lizenziert unter der GNU GPL v3 (Lizenztext im Ordner `stockfish`).
