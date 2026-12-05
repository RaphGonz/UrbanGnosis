# Urban Gnosis — dossier de conception

n**À lire d'abord : `MODE_EMPLOI.md`** (comment travailler avec Claude Code, faire une carte, ajouter du contenu).
À donner tel quel à Claude Code.

- `CLAUDE.md` : les règles pour l'IA de programmation.
- `GDD.md` : le jeu. Tableaux générés depuis `data/`.
- `workspace.dsl` : l'architecture C4. Voir avec Structurizr Lite :
  `docker run -it --rm -p 8080:8080 -v "$PWD":/usr/local/structurizr structurizr/lite` puis http://localhost:8080
- `data/` : tout le contenu (source de vérité). `schemas/` : un schéma par table.
- `outils/valider_donnees.py` : `pip install jsonschema`, puis `python3 outils/valider_donnees.py`.
- `outils/simuler_combat_prototype.py` : simulation Python (le vrai simulateur sera en Godot à J6).

Marqueurs dans `data/` : `a_concevoir` (prévu, pas encore écrit), `a_regler` (valeur provisoire).
