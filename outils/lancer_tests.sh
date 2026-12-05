#!/bin/sh
# Validateur + tests GUT headless. Code 1 si une étape échoue.
set -e
cd "$(dirname "$0")/.."
python outils/valider_donnees.py
godot --headless --import >/dev/null 2>&1
godot --headless -s addons/gut/gut_cmdln.gd -gexit
