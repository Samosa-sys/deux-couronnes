#!/bin/bash
# Lance Deux Couronnes. Lancer deux fois pour essayer le duel à deux sur le même PC.
cd "$(dirname "$0")" && exec godot --path jeu "$@"
