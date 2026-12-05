#!/bin/sh
# Tout vérifier : données, scripts, tests du moteur (GUT), test de fumée du jeu complet.
# Code 1 si une étape échoue (y compris une erreur de script, que GUT seul laisse passer).
cd "$(dirname "$0")/.."
python outils/valider_donnees.py || exit 1
python outils/suivi/serveur.py --verifier || exit 1
godot --headless --import >/dev/null 2>&1
journal=$(mktemp)
code=0
echo "--- Scripts"
godot --headless res://outils/verifier_scripts.tscn > "$journal" 2>&1 || code=1
grep -E "ÉCHEC|SCRIPT ERROR|échec" "$journal"
echo "--- Tests du moteur"
godot --headless -s addons/gut/gut_cmdln.gd -gexit > "$journal" 2>&1
grep -E "passed|Failed|SCRIPT ERROR|Parse Error" "$journal"
grep -qE "SCRIPT ERROR|Parse Error|Failed to load script" "$journal" && code=1
grep -q "All tests passed" "$journal" || code=1
echo "--- Test de fumée (hub → chapitre de test → boss → hub)"
godot --headless res://tests/fumee/test_fumee.tscn > "$journal" 2>&1 || code=1
grep -E "ÉCHEC|FUMÉE|SCRIPT ERROR" "$journal"
grep -q "FUMÉE : OK" "$journal" || code=1
rm -f "$journal"
[ $code -eq 0 ] && echo "TOUT EST VERT" || echo "ÉCHEC"
exit $code
