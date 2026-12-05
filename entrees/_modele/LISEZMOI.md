# Livrer un chapitre à Claude Code

Copie ce dossier en `entrees/<chapitre>/` (ex. `entrees/prologue/`). Remplis ce que tu as, laisse vide le reste.
Les `.txt` s'écrivent en français normal. Une ligne `clé : valeur` par info. `## titre` ouvre un nouveau bloc.
Ce que tu ne fournis pas reste `a_concevoir` (carré de couleur, texte provisoire « [à écrire] »).

| Fichier ou dossier | Ce que tu mets | Ce que je fais |
|---|---|---|
| `chapitre.txt` | lieu, élément, musique, problème de la ville, recrue, secret | `data/chapitres/<id>.json` |
| `ennemis.txt` | un bloc par ennemi et un pour le boss | `ennemis.json`, `groupes_ennemis.json`, IA |
| `techs.txt` | un bloc par tech | `competences.json` |
| `objets.txt` | coffres, stock du distributeur | `objets.json`, cibles des marqueurs |
| `dialogues.txt` | scènes, PNJ, SMS, répliques de combat et du hub | `scenes.json`, `dialogues/<perso>.json`, `textes/fr.json` |
| `carte.txt` | « peinte » ou un plan en caractères | `cartes/<id>.tscn` (marqueurs et cibles) |
| `images/sprites/<id>/<animation>/01.png…` | poses dans l'ordre. `<id>` = `perso.red`, `ennemi.xxx`, `pnj.xxx`. Animations : `repos marche attaque tech degats ko victoire` | `pipeline_sprite.py` |
| `images/portraits/<perso>.png` | portrait de dialogue | `sprites.json` |
| `images/tuiles/sol.png`, `murs.png` | planches de tuiles 16×16 collées en grille. Tout ce qui est dans `murs.png` bloque | TileSet avec collisions |
| `images/deco/<nom>.png` | objets de décor posés sur la carte | placés selon `carte.txt` |
| `audio/<musique.xxx ou son.xxx>.wav` | morceau brut | `pipeline_musique.py` (boucle : voir `chapitre.txt`) |

Nomme les choses avec des mots simples sans accents ni espaces (`chef_equipe`, pas « Chef d'équipe ») : ça devient l'ID.
Vérifie ensuite `NIGHT_REPORT.md` : tout ce que j'ai dû deviner y est listé.
