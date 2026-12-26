#!/bin/bash
# Vérifie que tous les scripts se compilent.
cd "$(dirname "$0")/.."
timeout 60 godot --headless --path . --import >/dev/null 2>&1
timeout 60 godot --headless --path . res://tests/compile.tscn 2>&1 | grep -E "Error|NON|verifies|reload" | head -${1:-60}
