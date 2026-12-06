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
| `images/sprites/<id>/<pose>/<direction>/01.png…` | images d'une pose dans l'ordre (voir « Sprites » plus bas) | `pipeline_sprite.py` |
| `images/portraits/<id>/<emotion>.png` | portraits de dialogue (voir « Portraits ») | `pipeline_portrait.py` |
| `images/tuiles/sol.png`, `murs.png` | planches de tuiles 16×16 collées en grille. Tout ce qui est dans `murs.png` bloque | TileSet avec collisions |
| `images/deco/<nom>.png` | objets de décor posés sur la carte | placés selon `carte.txt` |
| `audio/<musique.xxx ou son.xxx>.wav` | morceau brut | `pipeline_musique.py` (boucle : voir `chapitre.txt`) |

Nomme les choses avec des mots simples sans accents ni espaces (`chef_equipe`, pas « Chef d'équipe ») : ça devient l'ID.
## Sprites (liste officielle : `data/sprites.json`, `poses`)
`<id>` = `perso.red`, `ennemi.xxx`, `pnj.xxx`. Persos : 16×32 environ, case 32×48. Toutes les dimensions : `GDD.md` §14.
**Avec directions** : un sous-dossier `face`, `cote` (regard vers la **gauche**), `dos`. La droite = le côté retourné, ne la dessine pas.
**Sans direction** : les images directement dans le dossier de la pose (vue de face).

| Groupe | Poses avec directions | Poses sans direction |
|---|---|---|
| Carte | `debout` `marche` `course` | |
| Scènes | | `surprise` `joie` `reflexion` `tristesse` `oui` `non` `dort` `ko_sol` |
| Combat | `pret` `attaque` `tech_offensive` `rayon` `effet` `coup_recu` | `defaite` `victoire` |

Exemple : `images/sprites/perso.red/marche/cote/01.png 02.png 03.png 04.png`, `images/sprites/perso.red/victoire/01.png`.
Une pose qui manque : le jeu garde la pose précédente ; une direction qui manque : il prend une autre direction.
Ennemis : seulement les poses de combat utiles (souvent `pret`, `attaque`, `coup_recu`, `defaite`), `cote` suffit.

## Portraits (liste : `data/sprites.json`, `emotions`)
Une image fixe par émotion : `neutre joie colere tristesse surprise gene douleur determination`.
Exemple : `images/portraits/perso.red/colere.png`. Dessinés **regard vers la droite** (le jeu les retourne à droite de l'écran). Fond transparent.

Vérifie ensuite `NIGHT_REPORT.md` : tout ce que j'ai dû deviner y est listé.
