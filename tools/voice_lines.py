#!/usr/bin/env python3
"""Collects every fixed HELIOS sentence from the scripts (comment lines, _say() texts,
'HELIOS:' parts of end-of-game texts, campaign briefings) -> one line per sentence."""
import re, sys, pathlib
root = pathlib.Path(__file__).resolve().parent.parent
main = (root / "scripts/main.gd").read_text()
meta = (root / "scripts/meta.gd").read_text()
lines = []
def add(t):
    t = t.replace('\\n', ' ').strip()
    if t and '%' not in t and '[' not in t and t not in lines:
        lines.append(t)
for m in re.finditer(r'^const L_[A-Z_]+ := \[(.*?)\]$', main, re.M | re.S):
    for q in re.findall(r'"((?:[^"\\]|\\.)*)"', m.group(1)):
        add(q)
for q in re.findall(r'_say\("((?:[^"\\]|\\.)*)"', main):
    add(q)
for q in re.findall(r'_say\("((?:[^"\\]|\\.)*)" if', main):
    add(q)
for q in re.findall(r'HELIOS:\[/color\] ((?:[^"\\]|\\.)*?)(?:"|\\n)', main):
    add(q)
for key in ("brief", "win", "lose"):
    for q in re.findall(r'"%s": "((?:[^"\\]|\\.)*)"' % key, meta):
        add(q)
sys.stdout.write("\n".join(lines) + "\n")
