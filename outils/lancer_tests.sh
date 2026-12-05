#!/bin/sh
# Validateur + tests GUT headless. Code 1 si une étape échoue
# (y compris une erreur de script, que GUT seul laisse passer).
cd "$(dirname "$0")/.."
python outils/valider_donnees.py || exit 1
godot --headless --import >/dev/null 2>&1
journal=$(mktemp)
godot --headless -s addons/gut/gut_cmdln.gd -gexit 2>&1 | tee "$journal"
code=$?
if grep -qE "SCRIPT ERROR|Parse Error|Failed to load script" "$journal"; then
	echo "ÉCHEC : erreur de script (voir plus haut)"
	code=1
fi
grep -q "All tests passed" "$journal" || code=1
rm -f "$journal"
exit $code
