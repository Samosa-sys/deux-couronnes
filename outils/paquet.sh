#!/bin/bash
# Fabrique Deux-Couronnes.zip : le jeu prêt à lancer sous Windows et Linux. Usage : outils/paquet.sh [dossier de sortie]
# Il faut les modèles d'export de Godot (dans Godot : Éditeur, puis Gérer les modèles d'exportation).
set -e; cd "$(dirname "$0")/.."; SORTIE=$(realpath -m "${1:-exports}"); T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; N="$T/Deux Couronnes"; mkdir -p "$N/licences" "$SORTIE"
godot --headless --path jeu --import > /dev/null 2>&1 || true
for x in "Windows|Deux Couronnes.exe" "Linux|Deux Couronnes.x86_64"; do
  godot --headless --path jeu --export-release "${x%%|*}" "$N/${x##*|}" > "$T/journal" 2>&1 || { cat "$T/journal"; exit 1; }
  [ -s "$N/${x##*|}" ] || { cat "$T/journal"; exit 1; }
done
chmod +x "$N/Deux Couronnes.x86_64"; sed 's/$/\r/' outils/paquet/LISEZ-MOI.txt > "$N/LISEZ-MOI.txt"
sed 's/$/\r/' docs/credits.md > "$N/licences/Crédits.txt"; cp jeu/ui/polices/LICENSE "$N/licences/Polices P052 et Z003.txt"; cp jeu/ui/polices/COPYING "$N/licences/AGPL-3.0.txt"; cp outils/paquet/Godot.txt "$N/licences/Godot.txt"
rm -f "$SORTIE/Deux-Couronnes.zip"; (cd "$T" && zip -q -r -9 "$SORTIE/Deux-Couronnes.zip" "Deux Couronnes"); du -h "$SORTIE/Deux-Couronnes.zip"
