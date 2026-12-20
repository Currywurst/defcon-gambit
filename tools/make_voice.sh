#!/bin/sh
# Renders every HELIOS sentence (tools/voice_lines.py) with the macOS voice "Reed" to
# assets/voice/<md5 of the sentence>.wav. The game adds the computer filter at runtime.
set -e
cd "$(dirname "$0")/.."
mkdir -p assets/voice
python3 tools/voice_lines.py | while IFS= read -r line; do
  [ -z "$line" ] && continue
  h=$(printf "%s" "$line" | md5 -q)
  [ -f "assets/voice/$h.wav" ] && continue
  say -v Reed -r 158 -o "${TMPDIR:-/tmp}/helios_$h.aiff" "$line"
  afconvert -f WAVE -d LEI16@22050 -c 1 "${TMPDIR:-/tmp}/helios_$h.aiff" "assets/voice/$h.wav"
  rm -f "${TMPDIR:-/tmp}/helios_$h.aiff"
done
ls assets/voice/*.wav | wc -l
