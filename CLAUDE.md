# CLAUDE.md — Urban Gnosis

RPG ATB à la Chrono Trigger. Godot 4, GDScript, PC. Tu travailles la nuit ; Raphael contrôle le matin.
Documents : `GDD.md` (le jeu), `workspace.dsl` (l'architecture), `data/` (la source de vérité).

## Dix règles non négociables

1. **Aucun contenu dans le code.** Aucun nom, aucune tech, aucun chiffre d'équilibrage. Les constantes sont dans `data/balance.json`.
2. **Définition ≠ état.** La définition vient de `data/`. L'état (PV actuels, inventaire, billets) vit à l'exécution et dans la sauvegarde. La sauvegarde ne stocke que des IDs et des valeurs, avec un numéro de version.
3. **IDs textuels stables** avec préfixe (`perso.`, `element.`, `statut.`, `competence.`, `objet.`, `ennemi.`, `archetype.`, `groupe.`, `chapitre.`, `passif.`, `fin.`, `stat.`, `scene.`, `pnj.`, `musique.`, `son.`, `sprite.`, `texte.`). Jamais d'index. Un ID ne change pas une fois publié.
4. **Effets = liste de primitives** (liste fermée) : `degats`, `soin`, `appliquer_statut`, `retirer_statut`, `modifier_stat`, `ressource`, `changer_type`, `invoquer`, `declencher`. Règles de statut et de passif (liste fermée) : `bloquer_action`, `cible_aleatoire`, `bloquer_tags`, `bloquer_changement_type`, `ignorer_regles_combat`, `immunite`, `choisir_type_debut`.
5. **Un seul format de modificateur** (`stat`, `mode` plat | pourcent | multi, `valeur`) et **un seul pipeline** : `base → + plats → × (1 + Σ %) → × multiplicateurs → bornes → arrondi`.
6. **Formules dans un seul module** (`src/regles/formules.gd`), constantes lues dans `balance.json`. Pas d'interpréteur d'expressions.
7. **Un schéma par table** (`schemas/`). Le validateur doit passer avant chaque commit.
8. **Rechargement à chaud** de `data/` en développement.
9. **Le moteur de règles est pur** : classes `RefCounted`, aucun `Node`, aucune scène, aucun son. Il reçoit des Commandes et émet des événements sur le bus.
10. **Les retours sont des données** : `data/feedback.json` relie chaque événement à ses retours.

## Arborescence

```
data/        contenu (JSON)          schemas/   un schéma par table
cartes/      cartes Godot (*.tscn), dont hub.tscn   outils/    validateur, simulateur, pipelines, générateurs
src/donnees/      registre : chargement, vérification, accès par ID
src/regles/       PUR : formules, stats, combat, effets, ia, progression, secrets, economie, bus, rng
src/etat/         état de partie, sauvegarde versionnée
src/presentation/ autoloads (Donnees, Options, Controles, Audio, Interface, Jeu, Menus), carte, combat, interface
tests/            tests GUT du moteur ; tests/fumee/ test du jeu complet
```

Dépendances : `presentation → regles → donnees`. Jamais l'inverse. Les autoloads Godot sont seulement dans `presentation/`. Le moteur reçoit le registre et l'aléatoire par injection.

Noms de fichiers en français : `chapitres/*.json` (et non `chapters/`), `registre` (et non `Registry`).

## Commandes

```
sh outils/lancer_tests.sh                               # TOUT : données, scripts, tests GUT, test de fumée ; code 1 si erreur
python3 outils/valider_donnees.py                       # schémas + références + cartes .tscn ; code 1 si erreur
godot --headless -s addons/gut/gut_cmdln.gd -gexit      # tests du moteur
godot --headless -s outils/simuler_combat.gd -- 1000    # simulation (--chapitre <id>, --mondes <n>)
godot --headless res://tests/fumee/test_fumee.tscn      # jeu complet sans écran : hub → chapitre de test → boss → hub
godot res://tests/fumee/captures.tscn -- <dossier>      # captures d'écran (fenêtre)
python .claude/skills/musique-corriger/scripts/nettoyer_midi.py dump/<dossier> --mode dorien   # skill musique-corriger : stems MIDI Suno → 8 voix SNES + boucle
python outils/suivi/serveur.py --verifier             # fiche de suivi (SUIVI.bat) : suivi/plan.json + coches.json
godot --headless --export-release "Windows" build/UrbanGnosis.exe
```
Scripts qui utilisent les autoloads (Jeu, Interface…) : les lancer comme scène (`godot --headless res://….tscn`), pas avec `-s`.
```
```

Godot 4.7.2 : commande `godot` (lanceur dans `Desktop/GODOT`, ajouté au PATH utilisateur). GUT 9.7.1 dans `addons/gut/`, config `.gutconfig.json`.
Les nombres JSON arrivent en `float` dans Godot : caster en `int` là où il faut.

## Ajouter du contenu (zéro ligne de code)

- **Ennemi** : une entrée dans `data/ennemis.json` (archétype, élément, faiblesse, IA) + ses textes dans `data/textes/fr.json` → valider → simuler.
- **Tech** : une entrée dans `data/competences.json`. Rang 1–8 : puissance et coût viennent de `balance.json`, sauf surcharge. Doubles et triples : `categorie` + `persos`.
- **Secret** : conditions sur des compteurs dans `data/chapitres/<chapitre>.json`.
- **Réplique ou SMS** : `data/dialogues/<perso>.json`, état `normal`, `progres` ou `sain`.
- **Carte** : Raphael la peint dans l'éditeur : `cartes/<chapitre>.tscn`, copie de `cartes/modele.tscn` (racine `Carte`, champ `chapitre`). Tuiles et déco libres. Les points de jeu sont des marqueurs instanciés depuis `src/presentation/carte/marqueurs/` (`depart`, `combat`, `coffre`, `porte`, `pnj`, `distributeur`, `sauvegarde`, `activable`, `cable`, `embranchement`, `dialogue` = zone invisible qui lance une `scene.*`), champ `cible` = un ID. Le validateur lit les `.tscn`.
- **Arrêté municipal** : un statut `portee: "combat"` dans `data/statuts.json`, listé dans `arretes_municipaux` du Maire.
- **Scène ou PNJ** : `data/scenes.json`. **Son, musique** : `data/audio.json`. Musique Suno : composer avec le skill `musique-composer`, déposer les stems MIDI dans `dump/<dossier>/` → skill `musique-corriger` (`.claude/skills/musique-corriger/`) → `dump/<dossier>/propre/` (.mid 8 pistes, .json boucle, rapport.md). **Sprite** : `data/sprites.json`.
- **Effet visuel spécial** : `vfx/<tech>.json`. Sinon, l'effet par défaut vient du code (couleur = type, forme = zone).

## Quand toucher au code des règles

Autorisé : une nouvelle primitive ou règle (ajoute-la aussi au schéma `effet` et à `GDD.md` §13), une formule validée par Raphael, un bug.
Interdit : un cas particulier pour un ennemi, une tech ou un perso (`if id == ...`). Si une tech ne s'écrit pas avec les primitives, arrête-toi et écris le besoin dans `NIGHT_REPORT.md`.

## Patterns

Retenus : Type Object, composition d'effets, Command (joueur et IA produisent la même Commande), State (machine du combat ATB), Event Queue + Observer (bus avec priorités), Strategy (IA pondérée en données), aléatoire injecté à graine.
Écartés, ne pas ajouter : héritage par type de contenu, singletons dans le moteur, ECS, langage de script ou expressions dans les données, Dirty Flag.

## Marqueurs dans data/

`a_concevoir` = prévu, pas encore écrit. `a_regler` = valeur provisoire. Ne remplis jamais un `a_concevoir` de contenu d'histoire (noms, dialogues, techs) sans tâche explicite : c'est le travail de Raphael.

## Fin d'une tâche de nuit

Terminé seulement si : validateur vert, tests verts, simulation lancée et chiffres reportés tels quels dans le rapport, sans les comparer à une cible : Raphael juge. Un commit Git par tâche. Si les tests échouent, reviens au commit précédent. Écris `NIGHT_REPORT.md` : ce qui est fait, ce qui échoue, les décisions à prendre.

## Ordre de construction

1. Registre + validateur + schémas. 2. Moteur pur + simulateur headless. 3. Un combat à l'écran (1 perso, 2 ennemis, 3 techs) avec `feedback.json`. 4. Progression, secrets, état sain, sauvegarde. 5. Carte, carrefour, mondes. 6. Contenu en JSON seulement. 7. Ressenti et équilibrage.
