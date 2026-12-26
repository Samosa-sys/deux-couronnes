#!/bin/bash
# Quatre matchs entre ordinateurs, en parallèle. Usage : matchs.sh [niveau] [graines...]
cd "$(dirname "$0")/.."; D=$(mktemp -d); N=${1:-1}; shift; G=("$@"); [ ${#G[@]} = 0 ] && G=(1 2 3 4)
for g in "${G[@]}"; do timeout 110 godot --headless --fixed-fps 40 --path . res://tests/essai.tscn -- essai=match duree=1200 qualite=0 graine=$g niveau=$N > "$D/$g.txt" 2>&1 & done; wait
for g in "${G[@]}"; do echo "== graine $g"; grep -E "SCRIPT|^ *at: [a-z_]+ \(res|fin a|\{" "$D/$g.txt" | sort | uniq -c | sort -rn | head -6; grep " camp " "$D/$g.txt" | tail -${L:-2}; done; rm -r "$D"
