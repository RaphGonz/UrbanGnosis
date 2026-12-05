# Journal des observations de Raphael

## 5 décembre 2026 — Équilibrage par simulation
- **Jouer au hasard doit toujours faire perdre.** Le jeu doit punir le joueur qui ne réfléchit pas.
- **Les rythmes cibles ne sont pas la bonne méthode.** On ne peut pas fixer à l'avance des tours par héros, une durée ou des PV perdus.
- État actuel, à revoir : le simulateur fait jouer les héros avec `IA.choisir_heros` (meilleure tech, cible la plus faible), et compare à `balance.json` `rythme_cibles`. `CLAUDE.md` (« Fin d'une tâche de nuit ») exige encore ces cibles.
- **Décision** : on garde le simulateur intelligent. Il donne ses chiffres sans les comparer à rien ; Raphael juge si le temps est correct. `rythme_cibles` supprimé de `balance.json`.

## 5 décembre 2026 — Livraison d'un chapitre
- Le format de livraison doit être précis : dossier `entrees/<chapitre>/` copié depuis `entrees/_modele/`, un fichier texte par type de contenu, images et sons rangés par dossier.
- Constat : `pipeline_sprite.py` n'a qu'une animation `marche` (une direction). `SUIVI.md` J8 demande la marche en 4 directions.

## 5 décembre 2026 — Sprites et portraits
- Raphael : il faut beaucoup plus de poses que prévu (debout ×4 directions, marche, course, attaque, techs offensive / rayon / effet, surprise, sommeil, joie, victoire, défaite…). Portraits HD des persos en dialogue, à gauche ou à droite (comme Fire Emblem), avec beaucoup d'émotions.
- Recherche (videogamesprites.net, Crono) : environ 90 sprites animés par perso jouable (590 pour 7 persos). Seulement 3 directions dessinées : face, côté gauche, dos. Le côté droit est le côté gauche retourné.
  - Déplacement : debout, marche, course (×3 directions).
  - Expressions (scènes) : hocher la tête, secouer la tête, tête basse, réfléchir (×3) ; rire, choqué, cligner, yeux mi-clos (×2) ; clin d'œil.
  - Gestes (scènes) : bras droit, bras gauche, bras levés (face, dos), à genoux (×3), assis, dort assis, boit, dort, cas uniques de l'histoire.
  - Combat : prêt (3 images ×3), garde (×3), attaque (×3), lévitation (×3), sort (×3), coup reçu (×3), KO, victoire.
  - Carte du monde : petite version (×3 + marche).
- **Décisions** : 3 directions dessinées (face, côté, dos), droite = miroir. Combat en 3 directions. Scènes : une direction. Portraits : 8 émotions, images fixes.
- Fait : liste des poses et émotions dans `data/sprites.json` ; `pipeline_sprite.py` (sous-dossiers de direction) ; `pipeline_portrait.py` ; portraits gauche/droite dans les dialogues ; course sur la carte (maintenir Annuler).
- À trancher : l'écran est rendu en 384×216 puis agrandi (`stretch/mode = viewport`). Un portrait « HD » est donc réduit à cette résolution : un portrait de 96 px de haut à l'écran = 96 pixels de détail (comme Fire Emblem GBA). Pour de vrais portraits HD, il faut changer le mode d'affichage (`canvas_items`), au risque de pixels moins nets en mouvement.
