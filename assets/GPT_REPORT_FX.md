# DEFCON GAMBIT – Effekte und Ton

## Änderungen

Die öffentlichen Aufrufe in `scripts/fx.gd` und dem Autoload `scripts/sfx.gd` bleiben erhalten. Neu sind die Shader `assets/fx/pulse.gdshader` und `assets/fx/plume.gdshader`, der Generator `assets/sfx/make_sounds.py` und die 17 unten aufgeführten WAVs in `assets/sfx/`. Godot erzeugt die zugehörigen UID- und Importdateien. An Spielablauf, Modellen und Projekteinstellungen waren keine Änderungen nötig.

## Bild

| Funktion | Umsetzung |
|---|---|
| `glow_mat` | Das bisherige unbeleuchtete StandardMaterial3D mit Emission und optionaler Transparenz bleibt für die Brettmarkierungen erhalten. |
| `bolt` | Ein heller Kern und eine längere, additive Hülle verjüngen sich hinter der leuchtenden Spitze. Die Spitze erreicht das Ziel nach der übergebenen Dauer. |
| `lob` | Lichtkugel auf dem bisherigen Sinusbogen. Der Schweif folgt der Tangente und wächst mit der Fluggeschwindigkeit. |
| `beam` | Kern, zwei durchscheinende Hüllen und Licht am Ziel pulsieren gemeinsam. Aufbau und Abklingen liegen innerhalb der übergebenen Dauer. Die Ausrichtung funktioniert auch senkrecht. |
| `flash` | Kurzer horizontaler Lichtreflex vor einem weich auslaufenden, schattenlosen Punktlicht. |
| `sparks` | Schmale CPU-Partikel richten sich nach der Flugrichtung aus. Sie wechseln von Weiß über die Teamfarbe zu Glutrot, fallen und schrumpfen. |
| `shockwave` | Zwei konzentrische, additiv gezeichnete Wellen breiten sich knapp über dem Brett aus. Die äußere Kante berücksichtigt die Pixelbreite. |
| `fireball` | Sechs versetzt aufsteigende Wolken wechseln von einem heißen Kern zu Rauch. Prozedurales Rauschen formt die Ränder. Glut fliegt auseinander, eine dunkle Brandspur verblasst über 3,8 Spielsekunden. |

`pulse` zeichnet Reflexe und Ringe, `plume` Feuer, Rauch und die Brandspur. Die Effekte verwenden globale Koordinaten und an ihre Knoten gebundene Tweens. Der Boden liegt wie im bestehenden Spiel bei Y = 0. Die Brandspur ist eine flache Ebene und folgt keinen unebenen Oberflächen. Der Schweif des Bogenprojektils bildet nur die lokale Flugrichtung ab.

## Ton

Alle Quellen sind synthetisch. Der Generator kombiniert Sinusoszillatoren, Frequenzmodulation, gefiltertes Rauschen, Hüllkurven und kurze Reflexionen. Die Effekte teilen sich 20 Stimmen mit leichter Tonhöhen- und Pegelvariation. Bei voller Belegung fällt ein weiterer Aufruf aus. Die Atmosphäre hat eine eigene Stimme. Ein gemeinsamer Bus mit Hard-Limiter begrenzt Summenspitzen. Stummschalten stoppt laufende Stimmen. Die Atmosphäre beginnt beim erneuten Einschalten von vorn.

| WAV | Klang |
|---|---|
| click | Leiser Schalter mit kurzem Hochtonimpuls |
| select | Schalter mit zwei gestaffelten Bestätigungstönen |
| move | Dumpfer Kontakt mit mechanischem Nachklack |
| servo | Hochlaufender Motor mit pulsierenden Obertönen und kurzer Bremse |
| laser | Rauschimpuls, steiler Frequenzabfall und tiefer Anschlag |
| beam | Drei leicht gegeneinander verstimmte Träger, pulsierendes Rauschen und Abschaltton |
| boom | Mehrere Basslagen bis 38 Hz, breitbandiger Anriss und fünf verzögerte Rauschstöße |
| cannon | Kurzer Druckstoß mit metallischem Verschluss und Bassausklang |
| slash | Anschwellender Luftzug mit drei nachklingenden Metalltönen |
| thud | Kompakter Landestoß mit tiefer Resonanz und mechanischem Nachschlag |
| orb | Steigender, modulierter Ton über einem abfallenden Bassimpuls |
| check | Drei Warnimpulse im Tritonusabstand |
| win | Aufsteigendes D-Dur-Arpeggio mit tiefer Oktave |
| lose | Absteigende Tonfolge mit langem Ausklang |
| helios | Kurze digitale Tonfolge mit einer Sprechpause |
| spawn | Schnell aufsteigende Quinten und Oktaven |
| ambient | 20 Sekunden überblendete Schleife mit 49/50-Hz-Schwebung, Lüfterrauschen und vereinzelten Rechnertönen |

### Neu erzeugen

Im Projektordner mit Python 3 und der Standardbibliothek ausführen. Das erste Kommando überschreibt die erzeugten WAVs.

```sh
python3 assets/sfx/make_sounds.py
godot --headless --path . --import
```

Der Zufallsstartwert ist fest. Die Liste am Ende des Generators legt Dateinamen, Sekunden und Spitzenpegel fest. Ein zweiter Durchlauf erzeugte für alle 17 Dateien identische Prüfsummen. Die Dateien enthalten Mono-PCM mit 16 Bit und 44,1 kHz. Der höchste gemessene Einzelpegel lag bei 84 Prozent der Vollaussteuerung für `boom`.

## Prüfung und Grenzen

- Godot 4.7.2 importierte die Ressourcen und startete das Projekt für 60 Frames ohne Skriptfehler. Der vorgegebene Fehlerfilter blieb **nicht leer**. macOS verweigerte in dieser Umgebung den Zugriff auf Systemzertifikate, das Schreiben der Editor-Einstellungen und das Rotieren der Godot-Logs. Mit einem Logpfad in /tmp blieb beim Spielstart der Zertifikatsfehler bestehen.
- Ein separater Headless-Test rief alle Effekte unter einem verschobenen Elternknoten auf. Bei normalem Tempo und bei `Engine.time_scale = 3.5` lagen die drei Tween-Laufzeiten innerhalb von 0,04 Spielsekunden der Sollwerte. Nach Ablauf der Brandspur blieben jeweils null Effektknoten übrig.
- Im Test liefen alle 16 Effektstimmen gleichzeitig. Ein unbekannter Name belegte keine Stimme. Stummschalten stoppte Stimmen und Atmosphäre, Entstummen startete die angeforderte Atmosphäre erneut.
- Beim automatischen Beenden nach 60 Frames mit laufender Atmosphäre meldete Godot zwei verbliebene Audioobjekte (AudioStreamWAV und AudioStreamPlaybackWAV). Beim Test mit vorherigem Stummschalten und kurzer Auslaufzeit trat diese Warnung nicht auf.
- Der grafische Start mit `--shot` meldete macOS-Verbindungsfehler und lieferte bis zum Zeitlimit von 200 Sekunden keine Bilder. Der Headless-Treiber rendert keine Shader. Die Darstellung unter Forward+, die Bildrate und der Höreindruck der Mischung bleiben ungeprüft.
