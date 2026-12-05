# Mode d'emploi — pour Raphael

## Notre rythme
1. **Soir (toi)** : contenu (JSON dans `data/`, cartes dans Godot), demandes dans `SUIVI.md`.
2. **Nuit (Claude Code)** : tâches (CC), tests, un commit par tâche, `NIGHT_REPORT.md`.
3. **Matin (toi)** : lire `NIGHT_REPORT.md`, lancer le jeu, trancher les décisions.

## Vérifier avant de commit
```
sh outils/lancer_tests.sh
```
Validateur + tests. Tout doit être vert. Sinon, le message dit quel fichier et quelle ligne.

## Faire une carte
1. Dupliquer `cartes/modele.tscn` → `cartes/<chapitre>.tscn` (ex. `prologue.tscn`).
2. Sur la racine, champ `chapitre` dans l'inspecteur : ex. `chapitre.prologue`.
3. Peindre `Sol` et `Murs`. Déco libre dans `Deco`.
4. Glisser les marqueurs depuis `src/presentation/carte/marqueurs/` (dans `Marqueurs`) et remplir `cible` :

| Marqueur | `cible` |
|---|---|
| `depart` | — (un seul par carte) |
| `combat` | `groupe.*` (un groupe du chapitre) |
| `coffre` | `objet.*` ou `billets`, + `quantite` |
| `porte` | nom du nœud de la porte d'arrivée |
| `pnj` | `pnj.*` (dans `data/scenes.json`) |
| `dialogue` | `scene.*` — zone invisible : régler `taille` ; `une_fois` coché par défaut |
| `activable` | nom d'événement |
| `embranchement` | nom du chemin |
| `distributeur`, `sauvegarde`, `cable` | — |

5. Lancer `sh outils/lancer_tests.sh`.

Les marqueurs sont des carrés colorés visibles dans l'éditeur seulement. Leur effet en jeu arrive à J5.

## Ajouter du contenu (sans code)
- Ennemi : `data/ennemis.json` + noms dans `data/textes/fr.json`.
- Tech : `data/competences.json`. Objet : `data/objets.json`.
- Réplique de combat, SMS de Spam : `data/dialogues/<perso>.json`.
- Scène, PNJ : `data/scenes.json`. Musique, son : `data/audio.json`. Sprite : `data/sprites.json`.
- Arrêté municipal : un statut `"portee": "combat"` dans `data/statuts.json`, listé dans `arretes_municipaux` du Maire.
- Valeur d'équilibrage : `data/balance.json`.

Marqueurs : `a_concevoir` = prévu, pas écrit ; `a_regler` = valeur provisoire.

## Godot
- Godot 4.7.2 dans `Desktop/GODOT`. Commande `godot` dans un terminal (nouveau terminal si elle n'est pas trouvée).
- En jouant depuis l'éditeur, une modification dans `data/` est rechargée toute seule (moins d'une seconde).
