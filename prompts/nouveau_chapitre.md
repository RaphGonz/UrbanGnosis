# Tâche de nuit : construire un chapitre

> À coller à Claude Code. Remplacer `<chapitre>` (ex. `prologue`).

Construis le chapitre `<chapitre>` à partir de `entrees/<chapitre>/` (format : `entrees/_modele/LISEZMOI.md`).

1. **Lire** tout le dossier. Lister ce qui manque ou est ambigu. Ne rien inventer d'histoire : nom, réplique, tech ou scène absents → `a_concevoir`, texte « [à écrire] ».
2. **Données**, dans cet ordre : `elements`/`statuts` (si besoin) → `competences.json` → `ennemis.json` (IA traduite du « comportement ») → `groupes_ennemis.json` → `objets.json` → `chapitres/<chapitre>.json` → `scenes.json`, `dialogues/<perso>.json` → `textes/fr.json`. IDs avec préfixe, en minuscules, sans accent.
3. **Effets** : seulement les primitives et règles de `CLAUDE.md`. Si une tech ou un comportement ne s'écrit pas avec elles : ne pas coder de cas particulier, l'écrire dans `NIGHT_REPORT.md`.
4. **Images** : `python outils/pipeline_sprite.py entrees/<chapitre>/images/sprites/<id> <id> --taille <case>` par dossier (persos `32x48`, ennemis selon la taille, boss `64`). Tuiles : TileSet depuis `sol.png` et `murs.png` (collision sur toutes les tuiles de `murs.png`). Portraits et déco : `data/sprites.json`.
5. **Audio** : `python outils/pipeline_musique.py <fichier> <id> --debut <s> --fin <s>` avec les valeurs de `chapitre.txt`.
6. **Carte** : si « peinte », vérifier seulement les cibles des marqueurs. Sinon, copier `cartes/modele.tscn` en `cartes/<chapitre>.tscn`, peindre le plan de `carte.txt`, poser les marqueurs de la légende.
7. **Ne pas toucher** : code des règles, prix, durées et réglages d'équilibrage (`a_regler` reste `a_regler`).
8. **Vérifier** : `sh outils/lancer_tests.sh` vert. Lancer `godot --headless -s outils/simuler_combat.gd -- 1000 --chapitre chapitre.<chapitre>` et reporter les chiffres, sans les juger : la méthode d'équilibrage est en cours de refonte (`JOURNAL.md`).
9. **Finir** : un commit. `NIGHT_REPORT.md` : ce qui est fait, ce que j'ai dû deviner (avec le fichier et la ligne de `entrees/`), ce qui manque, les décisions à prendre.
