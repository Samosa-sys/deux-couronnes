#!/bin/bash
# Fabrique les zips à télécharger. Usage : outils/paquet.sh [dossier de sortie]
#   Deux-Couronnes.zip (Windows et Linux), Deux-Couronnes-Linux.zip, Deux-Couronnes-macOS.zip
# Il faut les modèles d'export de Godot (dans Godot : Éditeur, puis Gérer les modèles d'exportation).
# Tout se passe dans une copie du projet : on peut le garder ouvert dans Godot pendant ce temps.
set -e; cd "$(dirname "$0")/.."; SORTIE=$(realpath -m "${1:-exports}"); mkdir -p "$SORTIE"; T=$(mktemp -d -p "$SORTIE" .travail.XXXX); trap 'rm -rf "$T"' EXIT
cp -r --reflink=auto jeu "$T/jeu"
# Les Mac à puce Apple demandent un second format de textures, réglé dans la copie seulement.
# Dans export_presets.cfg, custom_features="etc2,astc" le fait entrer dans la version macOS (sans cela, Godot l'oublie).
grep -q '^\[rendering\]' "$T/jeu/project.godot"; sed -i 's|^\[rendering\]$|&\n\ntextures/vram_compression/import_s3tc_bptc=true\ntextures/vram_compression/import_etc2_astc=true|' "$T/jeu/project.godot"
godot --headless --path "$T/jeu" --import > "$T/journal" 2>&1 || { cat "$T/journal"; exit 1; }
exporter() { godot --headless --path "$T/jeu" --export-release "$1" "$2" > "$T/journal" 2>&1 && [ -s "$2" ] || { cat "$T/journal"; exit 1; }; }
dossier() {      # dossier <nom> : crée « Deux Couronnes » avec la notice et les licences
  D="$T/$1/Deux Couronnes"; mkdir -p "$D/licences"; sed 's/$/\r/' outils/paquet/LISEZ-MOI.txt > "$D/LISEZ-MOI.txt"; sed 's/$/\r/' docs/credits.md > "$D/licences/Crédits.txt"
  cp jeu/ui/polices/LICENSE "$D/licences/Polices P052 et Z003.txt"; cp jeu/ui/polices/COPYING "$D/licences/AGPL-3.0.txt"; cp outils/paquet/Godot.txt "$D/licences/Godot.txt"
}
dossier linux; exporter Linux "$D/Deux Couronnes.x86_64"; chmod +x "$D/Deux Couronnes.x86_64"
dossier pc; cp --reflink=auto -p "$T/linux/Deux Couronnes/Deux Couronnes.x86_64" "$D/"; exporter Windows "$D/Deux Couronnes.exe"
dossier mac; exporter macOS "$T/mac.zip"; unzip -q "$T/mac.zip" -d "$D"; [ -d "$D/Deux Couronnes.app" ]
emballer() { rm -f "$SORTIE/$2"; (cd "$T/$1" && zip -q -r -y -9 "$SORTIE/$2" "Deux Couronnes"); }
emballer pc Deux-Couronnes.zip & A=$!; emballer linux Deux-Couronnes-Linux.zip & B=$!; emballer mac Deux-Couronnes-macOS.zip & C=$!
wait $A; wait $B; wait $C; du -h "$SORTIE"/Deux-Couronnes*.zip
