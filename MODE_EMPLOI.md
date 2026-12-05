# Mode d'emploi — pour Raphael

Le code est écrit. Pour faire le jeu : remplir des JSON (`data/`), faire des images et des musiques, et les placer dans des scènes Godot. **Pas de code.**

## Notre rythme
1. **Soir (toi)** : contenu, cartes, demandes dans `SUIVI.md`.
2. **Nuit (Claude Code)** : tâches (CC), tests, un commit par tâche, `NIGHT_REPORT.md`.
3. **Matin (toi)** : lire `NIGHT_REPORT.md`, jouer, trancher les décisions.

## Vérifier (avant chaque commit)
```
sh outils/lancer_tests.sh
```
Données, scripts, tests du moteur, puis une partie jouée toute seule (hub → chapitre de test → boss → hub). Tout doit finir par **TOUT EST VERT**. Sinon le message dit quel fichier et quelle ligne.

## Jouer
- **F5** dans Godot : écran titre → nouvelle partie → hub.
- **F6** sur une carte ouverte : joue cette carte directement (partie neuve, chapitre de la carte commencé).
- **F1** en jeu (versions de développement) : menu debug — aller à un chapitre, finir un chapitre, rendre un perso sain, gagner le combat, +100 billets, recruter tout le monde, voir la fin, combat auto.
- Touches : flèches/ZQSD, Entrée/Espace/E = valider, Retour arrière/X = annuler, Échap/Tab = menu, V = vitesse ×2. Manette : croix, A, B, Start, Y. Changer les touches : Menu → Options → Touches.
- Sur la carte : **maintenir Annuler** = courir (`feedback.json`, `regles.carte.vitesse_course`).
- En combat : **maintenir Annuler 1 s** = fuir (pas contre un boss).

## Faire une carte de chapitre
1. Dupliquer `cartes/modele.tscn` → `cartes/<chapitre>.tscn` (le nom écrit dans `"carte"` du chapitre).
2. Racine : champ `chapitre` (ex. `chapitre.prologue`).
3. Peindre `Sol` et `Murs` (les tuiles de `Murs` bloquent le passage). Déco libre dans `Deco`.
   Tuiles de test : `src/presentation/carte/tuiles_test.tres`. Pour tes vraies tuiles : un TileSet avec une couche physique ; dessine la collision sur les tuiles de mur.
4. Glisser les marqueurs de `src/presentation/carte/marqueurs/` dans `Marqueurs`, remplir `cible` :

| Marqueur | `cible` | Se déclenche |
|---|---|---|
| `depart` | — (un seul) | — |
| `combat` | `groupe.*` (du chapitre) | en entrant ; l'ennemi est visible |
| `boss` | — (boss du chapitre) | en entrant ; victoire = pièce + tech + retour au hub |
| `coffre` | `objet.*` ou `billets`, + `quantite` | valider, une fois |
| `porte` | nom de la porte d'arrivée | en entrant |
| `pnj` | `pnj.*` | valider (répliques à tour de rôle) |
| `dialogue` | `scene.*` | en entrant ; zone réglable (`taille`, `une_fois`) |
| `recrue` | `scene.*` (facultatif) | en entrant : la recrue du chapitre rejoint l'équipe |
| `distributeur` | — (stock du chapitre) | valider |
| `sauvegarde` | — | valider : soin complet + sauvegarde |
| `cable` | — | valider (compte pour `cables_debranches`) |
| `embranchement` | nom du chemin (`boueux`, `facile`…) | en entrant : événement `chemin_<nom>_pris` |
| `activable` | nom d'événement | valider : événement `activable` |

5. `sh outils/lancer_tests.sh`. Il refuse un départ manquant, une cible inconnue ou du mauvais type, un groupe qui n'est pas au chapitre, une porte qui ne mène nulle part ; il avertit si un groupe n'est pas placé.

## Le hub (`cartes/hub.tscn`)
Une carte comme les autres, racine avec `chapitre` vide. Marqueurs propres au hub :
- `perso` (cible `perso.*`) : le perso apparaît quand il est recruté. Valider → **Discuter** ou **Emmener au prochain chapitre**.
- `carrefour` : choisir le chapitre. Il faut le bon nombre de partenaires (Red + partenaires + recrue du chapitre = taille de `balance.json`, `equipe`).
- `sauvegarde`, `pnj`, `dialogue`, `porte`, `coffre` marchent aussi. Pas de combat au hub.

Répliques du hub : `data/dialogues/<perso>.json`, `"declencheur": {"evenement": "hub"}`, `"etat": "normal"` ou `"sain"`.

## Positions en combat
`src/presentation/combat/formation.tscn` : déplace `Heros1..3` et `Ennemis1..3` (positions autour du point de rencontre). Les zones des techs (cercle, ligne, cône) utilisent ces positions.

## Ajouter du contenu (JSON)
| Quoi | Où |
|---|---|
| Ennemi | `data/ennemis.json` (archétype, élément, faiblesse, `ia`) + nom dans `data/textes/fr.json` |
| Groupe de combat | `data/groupes_ennemis.json`, puis dans `"groupes"` du chapitre |
| Boss | ennemi avec `"phases"` ; `ia[].phase` (comportement d'une phase), `ia[].preparee` (annoncé un tour avant), `ia[].charge` + `attaque_chargee.tours_charge` |
| Conditions de l'IA | `ia[].si` : `pv_inf`, `pv_sup_egal` (en %), `tous_les_n_tours`, `cible_sans_statut`, `soi_sans_statut` ; `ia[].cible` : `heros_aleatoire`, `heros_pv_min`, `heros_pv_max`, `soi`, `allie_aleatoire`, `allie_pv_min` |
| Tech | `data/competences.json` : `persos`, `rang` (puissance et coût de `balance.json`), `ciblage`, `zone`, `tags` (`contact`, `analyse`…), `effets`. Double/triple : `categorie` + 2 ou 3 `persos` |
| Effet visuel spécial | `"vfx": "vfx/<nom>.tscn"` sur la tech (une scène à toi). Sinon effet par défaut : couleur de l'élément, forme de la zone |
| Objet | `data/objets.json` ; stock du distributeur : `"boutique"` du chapitre |
| Statut | `data/statuts.json` |
| Arrêté municipal | statut avec `"portee": "combat"` ; une tech du Maire l'applique (`appliquer_statut`) ; liste-le dans `arretes_municipaux` |
| Secret | `"secret"` du chapitre : `conditions` sur les compteurs (liste plus bas), `progres` (réplique de progrès) |
| Réplique de combat | `data/dialogues/<perso>.json` : `etat` normal / progres / sain, `declencheur`, `chance`, `une_fois` |
| SMS de Spam | `data/dialogues/spam.json`, `declencheur` (ex. `{"evenement": "combat_fin", "numero": 2}`) |
| Scène | `data/scenes.json` : `lignes` [{qui, texte}] ; jouée par un marqueur `dialogue`/`recrue`, ou par un `declencheur` |
| PNJ | `data/scenes.json`, liste `pnj` |
| Fin | `data/fins.json` ; `"scene"` facultative |
| Billets comparés à un objet réel | `data/feedback.json`, `regles.comparaisons_billets` : `[{"billets": 50, "texte": "texte.…"}]` |
| Réglages | `data/balance.json` (combat) ; `data/feedback.json` `regles` (vitesse de marche, écart des suiveurs, tailles, musiques du titre et du hub, couleurs) |
| Apparence de l'interface | `src/presentation/interface/theme.tres` (police, cadres) dans l'éditeur |

Marqueurs : `a_concevoir` = prévu, pas écrit ; `a_regler` = valeur provisoire.

**Événements** pour les déclencheurs : `chapitre_debut`, `combat_debut`, `combat_fin`, `combat_victoire`, `defaite` (`meme_combat`), `tour_heros`, `tech_lancee` (`perso`, `competence`, `element`), `attaque_contact`, `degats_infliges`, `soin_lance`, `soin_recu`, `statut_applique` (`statut`), `ko_subi`, `reanimation_recue`, `type_change`, `ko_allie`, `ennemi_ko`, `boss_vaincu`, `attaque_preparee`, `phase_change`, `objet_utilise`, `secret_progres`, `cable_debranche`, `chemin_<nom>_pris`, `activable` (`nom`), `hub`.

**Compteurs des secrets** : `techs_lancees_element` (perso, element), `analyses`, `soins_lances`, `soins_recus`, `ko_subis`, `reanimations_recues`, `changements_type` (perso), `dernier_coup_boss`, `dernier_coup_boss_tag`, `actions_pendant_charge`, `cables_debranches`, `chemins_faciles_pris`, `pieces`, `persos_sains`.

## Images
```
python outils/pipeline_sprite.py <dossier> perso.red --taille 32x48 [--palette palette.png] [--ips 8]
python outils/pipeline_portrait.py <dossier> perso.red [--hauteur 96]
```
**Sprites** : `<dossier>` contient un sous-dossier par pose (liste : `data/sprites.json`, `poses`). Pose avec directions : sous-dossiers `face`, `cote` (regard à gauche), `dos` ; la droite est le côté retourné. Détail et tableau des poses : `entrees/_modele/LISEZMOI.md`. Échelle Chrono Trigger (écran 384×216) : persos ≈ 16×32 dans une case `32x48`, ennemis 16 à 32, boss 64, objets `16`, tuiles 16×16. Résultat : `sprites/<nom>.png` + entrée dans `data/sprites.json`. Marche pour `perso.*`, `ennemi.*`, `archetype.*`, `pnj.*` et `marqueur.*`. Sans sprite : carré de couleur.
Quelle pose pour quel moment du jeu : `data/feedback.json`, `regles.poses`. Une tech peut choisir sa pose (`"pose": "rayon"` dans `competences.json`).
**Portraits** : `<dossier>/<emotion>.png` (liste : `data/sprites.json`, `emotions`), regard vers la droite. Dans une scène : `"emotion": "colere"`, et en option `"cote": "droite"`, `"pose": "surprise"` (`data/scenes.json`). Taille à l'écran : `feedback.json`, `regles.portraits.hauteur`.

## Musiques et sons
```
python outils/pipeline_musique.py <fichier> musique.ch1_centrale --debut 2.5 --fin 94.0
python outils/pipeline_musique.py <fichier> son.critique
```
Coupe la boucle, règle le volume, convertit en OGG, remplit `"fichier"` dans `data/audio.json`. Chaque son est lié à un événement de `feedback.json` ; la hiérarchie des sons est dans `feedback.json`.

## Équilibrage
```
godot --headless -s outils/simuler_combat.gd -- 1000 [--chapitre chapitre.ch1_centrale] [--mondes 1]
```
Victoires, tours par héros, durée, PV perdus. Pas de cible : c'est toi qui juges.

## Exporter
Godot → Projet → Exporter → **Windows**, ou :
`godot --headless --export-release "Windows" build/UrbanGnosis.exe`

## Godot
Godot 4.7.2 dans `Desktop/GODOT`, commande `godot` (nouveau terminal si elle n'est pas trouvée). Dans l'éditeur, une modification de `data/` est rechargée toute seule pendant le jeu.
