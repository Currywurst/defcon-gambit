#!/usr/bin/env python3
"""Merges generator output (JSON lines) into assets/puzzles.json: dedupes positions, sorts by rating."""
import json, sys, pathlib
out = pathlib.Path(__file__).resolve().parent.parent / "assets/puzzles.json"
seen, items = set(), []
for f in sys.argv[1:]:
    for line in open(f):
        line = line.strip()
        if not line:
            continue
        p = json.loads(line)
        key = " ".join(p["fen"].split(" ")[:4])
        if key in seen:
            continue
        seen.add(key)
        items.append(p)
items.sort(key=lambda p: (p["rating"], p["fen"]))
out.write_text(json.dumps(items, ensure_ascii=False, separators=(",", ":")))
kinds = {}
for p in items:
    kinds[p["kind"]] = kinds.get(p["kind"], 0) + 1
print(len(items), "Rätsel", kinds)
