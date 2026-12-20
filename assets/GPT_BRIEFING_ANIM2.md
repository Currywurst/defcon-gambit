# DEFCON GAMBIT – Sonder-Animationen (Auftrag an GPT)

Die sechs Figuren unter `assets/blender/<name>.blend` haben je fünf Actions (Idle, Walk, Attack,
Hit, Victory, 30 fps, siehe `assets/GPT_REPORT.md`). Ergänze **zwei neue Actions** und exportiere
die GLBs neu. Alles andere bleibt exakt wie es ist.

## 1. König: `Checkmated` – 2,5 s (Frames 0–75)
Der König ist schachmatt und bricht zusammen, kinoreif in drei Akten:
- 0–20: Er taumelt getroffen zurück, der Kopf ruckt hoch, das Schwert sinkt.
- 20–45: Er geht schwer in die Knie, das Schwert fällt ihm aus der Hand und kippt zur Seite
  (Sword-Knochen löst sich sichtbar von der Hand und landet flach auf dem Sockel).
- 45–75: Der Oberkörper sackt nach vorn, der Kopf sinkt auf die Brust; Endpose bleibt liegen
  (keine Rückkehr zu Idle). Der Umhang folgt dem Oberkörper.
- Die Figur bleibt auf dem eigenen Sockel (Root bewegt sich höchstens 0,1 m).

## 2. Bauer: `Promote` – 1,5 s (Frames 0–45)
Der Bauer erreicht die letzte Reihe und verwandelt sich (das Spiel tauscht ihn bei Frame 45 per
Lichtblitz gegen die neue Figur):
- 0–12: Er geht tief in die Hocke, das Gewehr vor der Brust.
- 12–30: Er streckt sich kraftvoll nach oben (Root hebt 0,25 m vom Boden ab), Arme weit
  ausgebreitet, das Gewehr nach oben gereckt.
- 30–45: In der Luft eine volle Drehung um die Hochachse, Endpose schwebend, Arme ausgebreitet.

## Regeln
- Bestehende Actions, Knochennamen, Mesh, Materialien, Maßstab und Ursprung **nicht verändern**.
- Nur `king.blend` und `pawn.blend` anfassen; danach `assets/models/king.glb` und
  `assets/models/pawn.glb` mit **allen sieben** bzw. sechs Actions exportieren (gleiche
  Exporteinstellungen wie bisher: +Y oben, Animationen als einzelne Clips, Namen exakt wie oben).
- Vorschaubilder: `assets/previews/king_checkmated.png` (Frames 10, 35, 75 nebeneinander) und
  `assets/previews/pawn_promote.png` (Frames 6, 24, 40 nebeneinander), je 1500 × 500.
- Prüfe nach dem Export per Blender-Skript: Clipnamen und -längen im GLB, alte Clips unverändert
  (Länge), Bodenlage in Frame 0.
- Bericht auf Deutsch in `assets/GPT_REPORT_ANIM2.md`: was gemacht wurde, Prüfergebnisse, Grenzen.
- Keine absoluten lokalen Pfade in Berichte oder Skripte schreiben (nur relative Pfade).
- Blender: `/opt/homebrew/bin/blender` im Hintergrundmodus (`-b`).
