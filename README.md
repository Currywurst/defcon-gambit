# DEFCON GAMBIT

Ein 3D-Kampfschach im Stil der Kalter-Krieg-Kommandozentralen: Jede geschlagene Figur wird als
kleine Kampfszene inszeniert. Gegner ist **HELIOS**, angetrieben von **Stockfish**.

![War Room](assets/previews/warroom.png)

## Funktionen

- **Spiel gegen HELIOS** (Stockfish, einstellbare Stärke) oder zu zweit an einem Rechner
- **Kampfszenen** für alle sechs Figurenarten, mit Animationen, Effekten und Sounds
- **War Room** in 3D mit Wandbildschirmen, die live die Stockfish-Analyse zeigen:
  Suchtiefe, Hauptvariante, Bewertung, Bewertungsverlauf, Partieprotokoll
- **DEFCON-Anzeige**, die sich nach der Bewertung der Stellung richtet
- **Tipp-Taste** (H): Stockfish zeigt den besten Zug als leuchtenden Pfeil auf dem Brett
- **Schachschule** mit 21 Lektionen, Erklärungen wahlweise für Kinder oder Erwachsene:
  - Eröffnungen: Italienisch, Spanisch, Damengambit, Londoner System, Sizilianisch,
    Französisch, Caro-Kann, Skandinavisch
  - Berühmte Fallen: Schäfermatt, Narrenmatt, Seekadettenmatt, Elefantenfalle,
    Englund-Gambit-Falle, Blackburne-Falle, Arche-Noah-Falle
  - Taktik: Grundreihenmatt, Damenmatt, Treppenmatt, Springergabel, Spieß, Bauerngabel
  - Geschaffte Lektionen werden abgehakt und gespeichert

## Voraussetzungen

- [Godot 4.7](https://godotengine.org/) (Forward+)
- [Stockfish](https://stockfishchess.org/) unter `/opt/homebrew/bin/stockfish`,
  `/usr/local/bin/stockfish`, `/usr/bin/stockfish` oder `/usr/games/stockfish`.
  Ohne Stockfish spielt HELIOS mit einem einfachen eingebauten Notfallkern.

Auf dem Mac mit Homebrew:

```bash
brew install godot stockfish
```

## Starten

```bash
godot --path .
```

Auf dem Mac geht auch ein Doppelklick auf `DEFCON Gambit starten.command`.

## Steuerung

| Eingabe | Wirkung |
|---|---|
| Linke Maus | Figur wählen und ziehen |
| Rechte Maus ziehen / zwei Finger wischen / Pfeiltasten | Kamera drehen |
| Mausrad / Pinch / + − | Zoom |
| Leertaste (halten) | Kampfszene beschleunigen |
| H | Tipp: bester Zug als Pfeil |
| ⌫ | Zug zurück |
| ESC | Menü |
| F11 | Vollbild |
| M | Effekte an/aus |

## Aufbau

- `scripts/main.gd`: Spielablauf, Kamera, HUD, Kampfszenen, Schachschule
- `scripts/chess_logic.gd`: Schachregeln (per Perft-Test geprüft)
- `scripts/engine.gd`: Anbindung an Stockfish über UCI
- `scripts/lessons.gd`: Inhalte der Schachschule
- `scripts/piece.gd`, `fx.gd`, `sfx.gd`: Figuren, Effekte, Sounds
- `assets/models/`: Figuren, Brett und War Room als glTF, in Blender modelliert
  (Quelldateien in `assets/blender/`)
- `tests/`: Perft-, Engine- und Lektionstests

## Tests

```bash
godot --headless --path . --script tests/perft.gd
godot --headless --path . --script tests/lessons_test.gd
```
