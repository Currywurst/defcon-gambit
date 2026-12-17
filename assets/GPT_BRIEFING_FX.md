# Auftrag 2: Effekte und Sounds für "DEFCON GAMBIT"

Projekt: `.` (Godot 4.7, GDScript, Forward+).
Godot liegt unter `/opt/homebrew/bin/godot`. Das Spiel ist ein 3D-Schach im War-Room-Stil eines
Kalten-Kriegs-Kommandozentrums mit Sci-Fi-Einschlag. Jeder Schlagzug ist eine kurze Kampfszene
zwischen zwei animierten Kampfroboter-Figuren (Modelle aus dem ersten Auftrag, siehe `assets/GPT_REPORT.md`).
Teamfarben: Weiß glüht cyan `Color(0.25, 0.85, 1.0)`, Schwarz glüht orange-rot `Color(1.0, 0.33, 0.10)`.

Ziel: Die visuellen Effekte und alle Sounds deutlich hochwertiger machen ("high polished", kinoreif,
satt und wuchtig, aber nicht kitschig). Derzeit sind beide sehr einfach.

## Was du ändern darfst
- `scripts/fx.gd` – komplett neu schreiben erlaubt.
- `scripts/sfx.gd` – komplett neu schreiben erlaubt (Autoload `Sfx`).
- Neue Dateien unter `assets/fx/` (Shader `.gdshader`, Texturen, Partikel-Ressourcen) und `assets/sfx/` (Sounddateien).
- **Nicht ändern:** `scripts/main.gd`, `scripts/piece.gd`, `scripts/chess_logic.gd`, `scripts/engine.gd`,
  `scripts/ui_kit.gd`, `project.godot`, `assets/models/`. Wenn du dort etwas bräuchtest, schreibe es in den Bericht.

## Schnittstellen, die exakt erhalten bleiben müssen (main.gd ruft sie so auf)
`scripts/fx.gd` (Klasse ohne class_name, wird per `preload` als `Fx` genutzt, alles `static`):
- `glow_mat(c: Color, energy := 5.0, alpha := 1.0) -> StandardMaterial3D` (auch für Markierungen am Brett genutzt; darf schöner werden, muss aber ein StandardMaterial3D bleiben)
- `bolt(root, from, to, c, dur := 0.16, radius := 0.022, length := 0.26) -> Tween` – Laserschuss des Bauern (Tween endet, wenn der Schuss ankommt)
- `lob(root, from, to, c, dur := 0.5, arc := 1.2) -> Tween` – Projektil im Bogen (Turm-Granate, Dame-Energiekugel); main.gd wartet auf `.finished`
- `beam(root, from, to, c, dur := 0.8) -> Tween` – Energiestrahl des Läufers, auch Strahlen vom Himmel auf den König bei Matt
- `flash(root, pos, c, energy := 8.0, rng := 3.5, dur := 0.45) -> void` – Lichtblitz (Mündung, Einschlag)
- `sparks(root, pos, c, amount := 70, speed := 4.0) -> void` – Funken
- `shockwave(root, pos, c, size := 2.6) -> void` – Druckwelle am Boden
- `fireball(root, pos, c, size := 0.6) -> void` – Explosion beim Tod einer Figur
`root` ist ein Node3D in der Szene, Positionen sind global. Effekte müssen sich selbst aufräumen (queue_free).
Die Funktionen werden auch mit `Engine.time_scale = 3.5` aufgerufen (Leertaste beschleunigt) – nichts darf davon kaputtgehen.

`scripts/sfx.gd` (Autoload `Sfx`, extends Node):
- `play(name: String, pitch := 1.0) -> void`
- `ambient(on: bool) -> void` – Hintergrund-Atmosphäre (War Room: tiefes Brummen, entfernte Rechner, gelegentliches Piepen)
- `var muted: bool` (main.gd liest und setzt `Sfx.muted`, Taste M)
- Benötigte Soundnamen: `click` (UI-Button), `select` (Figur gewählt), `move` (Figur abgesetzt), `servo` (Figur läuft, Robotermotor),
  `laser` (Gewehrsalve, einzelner Schuss), `beam` (Energiestrahl, ca. 0.8 s), `boom` (Explosion/Tod einer Figur),
  `cannon` (Kanonenschuss), `slash` (Schwerthieb), `thud` (schwerer Aufprall, Springer landet), `orb` (Energiekugel abgefeuert),
  `check` (Schach-Warnung, Alarm), `win`, `lose`, `helios` (KI-Computer spricht/meldet sich, digitales Zirpen), `spawn` (Bauernumwandlung).
  Für unbekannte Namen darf `play` nichts tun.
- Mehrere Sounds müssen gleichzeitig spielen können. Leichte Zufallsvariation (Tonhöhe/Lautstärke) ist erwünscht.

## Vorgaben
- **Sounds:** alle selbst erzeugt (Synthese), keine Downloads, keine fremden Samples. Erlaubt: eigene Python-Skripte
  (nur Standardbibliothek, numpy ist nicht installiert), `sox` (/opt/homebrew/bin/sox), `ffmpeg`, oder Synthese in GDScript.
  Ergebnis bevorzugt als `.wav` (44.1 kHz) unter `assets/sfx/` und in sfx.gd geladen. Legt das Generator-Skript mit ab
  (z. B. `assets/sfx/make_sounds.py`), damit man die Sounds neu erzeugen kann. Lautstärken untereinander abmischen,
  nichts übersteuert, Explosionen mit Tiefbass, Laser knackig, UI-Sounds dezent.
- **Effekte:** in Godot gebaut (GPUParticles3D/CPUParticles3D, eigene Shader, Licht, Decals, Mesh-Effekte). Ideen:
  Mündungsfeuer, Laserbolzen mit Kern und Glow-Hülle, Strahl mit flackerndem Kern, Hitze-Verzerrung, Rauch und Glutteilchen
  nach Explosionen, Brandspuren am Boden (Decal, verblasst nach einigen Sekunden), Funken mit Schweif, Druckwelle als Shader-Ring.
  Performance im Blick behalten (es laufen nie mehr als ein, zwei Effekte gleichzeitig, aber es soll flüssig auf einem Mac laufen).
- Keine externen Assets, keine Downloads, keine API-Schlüssel.

## Prüfen
1. Kompilieren: `cd . && godot --headless --path . --import && timeout 30 godot --headless --path . --quit-after 60 2>&1 | grep -E "SCRIPT ERROR|ERROR" -A2` – muss leer sein.
2. Optional visuell: `timeout 200 godot --path . -- --shot` spielt eine Testpartie mit allen sechs Kampftypen und legt
   Screenshots in `shots/` ab (b_P_*, b_Q_*, b_B_*, b_N_*, b_K_*, b_R_*). Diese ansehen und Effekte nachbessern.
   Danach den Ordner `shots/` wieder löschen.
3. Bericht nach `assets/GPT_REPORT_FX.md`: welche Dateien neu/geändert, was jeder Effekt und Sound jetzt macht,
   wie man die Sounds neu erzeugt, bekannte Schwächen.
