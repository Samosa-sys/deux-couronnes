#!/bin/bash
# Lance en parallèle : règles, quêtes, ouvriers, duel réseau (hôte + invité), didacticiel et un match entre deux ordinateurs.
cd "$(dirname "$0")/.."; D=$(mktemp -d); F='^$|Godot|construction|leaked|cleanup|still in use|clear \('
# --fixed-fps : temps simulé, aussi vite que le processeur le permet, avec des pas identiques au vrai jeu
lance() { local v=(); case $1 in regles|missions|ouvriers|match*) v=(--fixed-fps 40);; esac; timeout 110 godot --headless "${v[@]}" --path . res://tests/essai.tscn -- qualite=0 dossier="$D" "${@:2}" 2>&1 | grep -vE "$F" | cut -c1-300 > "$D/$1.txt"; }
lance regles essai=regles & lance missions essai=missions & lance ouvriers essai=ouvriers & lance hote essai=hote & lance invite essai=invite & lance match essai=match duree=600 graine=${1:-5} & wait
for t in regles missions ouvriers hote invite match; do echo "=== $t"; if [ $t = regles ] || [ $t = missions ] || [ $t = ouvriers ]; then grep -vE "^ok" "$D/$t.txt" | head -20; elif [ $t = match ]; then tail -6 "$D/$t.txt"; else head -${2:-24} "$D/$t.txt"; fi; done; rm -r "$D"
