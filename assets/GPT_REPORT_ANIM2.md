# DEFCON GAMBIT – Sonder-Animationen

## Umsetzung

- `blender/king.blend` erhielt die Action `Checkmated` mit 30 fps und den Frames 0–75.
  Die Bewegung ist in Taumeln, Einknicken mit fallendem Schwert und dem abschließenden
  Nach-vorn-Sacken aufgebaut. Der Root bleibt nahe am Sockel.
- `blender/pawn.blend` erhielt die Action `Promote` mit 30 fps und den Frames 0–45.
  Die Action enthält Hocke, kraftvolles Strecken mit 0,25 m Root-Anhebung sowie eine
  vollständige Drehung um die Hochachse in der Luft.
- `models/king.glb` und `models/pawn.glb` wurden mit den vorhandenen Materialien, dem
  Skelett und den Einzelclips neu exportiert.
- Die Vorschaubilder `previews/king_checkmated.png` und `previews/pawn_promote.png`
  liegen jeweils in 1500 × 500 Pixeln vor.

## Prüfergebnisse

Die GLB-Animationen wurden nach dem Export mit `blender/verify_anim2_glb.py` aus den
GLB-JSON-Chunks gelesen. Die Sampler wurden nach ihren ausgegebenen
Transformationswerten geprüft:

| Datei | Clips | neue Clipdauer | bisherige Clipdauern |
|---|---|---:|---|
| `models/king.glb` | Attack, Checkmated, Hit, Idle, Victory, Walk | 2,5 s | 1,2 / 0,5 / 2,0 / 1,5 / 1,0 s |
| `models/pawn.glb` | Attack, Hit, Idle, Promote, Victory, Walk | 1,5 s | 1,2 / 0,5 / 2,0 / 1,5 / 1,0 s |

Die neuen GLB-Sampler zeigen deutliche Unterschiede:

- `Checkmated`: Root-Translation z = 0,000 / 0,035 / 0,035 m bei t = 0 / 1,25 / 2,50 s;
  Body-Rotation x = 0,000 / 0,043 / 0,497 (Quaternion-x-Sampler); die Sword-Rotation
  endet bei Quaternion `(0,078, -0,062, -0,622, 0,777)` statt `(0,0,0,1)`.
- `Promote`: Root-Translation y = 0,000 / 0,146 / 0,250 m bei t = 0 / 0,75 / 1,50 s;
  die Arm-L-Rotation erreicht am Ende Quaternion `(0,0,-0,501,0,865)`, und die Root-
  Rotation durchläuft während des letzten Drittels eine volle Umdrehung.

Die alten Clips wurden ebenfalls aus den GLB-Samplern gelesen. Ihre Dauern und Kanalzahlen
blieben unverändert: Attack 1,2 s / 24 Kanäle, Hit 0,5 s / 24, Idle 2,0 s / 24,
Victory 1,5 s / 24 und Walk 1,0 s / 24. Die Korrektur schreibt ausschließlich in die
neuen Actions; bestehende Actions und ihre Sampler wurden nicht bearbeitet.

Die Action-Frames in den beiden BLEND-Dateien wurden per Blender geprüft; `Checkmated`
endet bei Frame 75, `Promote` bei Frame 45. In Frame 0 liegt der Root am Ursprung;
beim König beträgt die Root-Verschiebung maximal 0,035 m, beim Bauern startet sie bei 0 m.

## Grenzen

Die Vorschauen wurden neu mit Blender/Cycles auf der CPU gerendert und als 3er-Layouts
für die geforderten Frames 10/35/75 beziehungsweise 6/24/40 gespeichert. EEVEE und
Workbench waren headless wegen des fehlenden Metal-Geräts nicht verwendbar; Cycles CPU
liefert die sichtbaren, bewegten Vorschauen zuverlässig.

Das Briefing nennt für den König sieben Actions, obwohl fünf vorhandene Actions plus eine
neue Action rechnerisch sechs ergeben. Exportiert wurden die sechs tatsächlich vorhandenen
Clips; beim Bauern sind es ebenfalls sechs.
