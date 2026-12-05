# Journal des observations de Raphael

## 5 décembre 2026 — Équilibrage par simulation
- **Jouer au hasard doit toujours faire perdre.** Le jeu doit punir le joueur qui ne réfléchit pas.
- **Les rythmes cibles ne sont pas la bonne méthode.** On ne peut pas fixer à l'avance des tours par héros, une durée ou des PV perdus.
- État actuel, à revoir : le simulateur fait jouer les héros avec `IA.choisir_heros` (meilleure tech, cible la plus faible), et compare à `balance.json` `rythme_cibles`. `CLAUDE.md` (« Fin d'une tâche de nuit ») exige encore ces cibles.
- Question ouverte : par quoi remplacer la mesure ? (Piste à discuter, non décidée : un joueur au hasard doit perdre presque toujours ; un joueur qui utilise faiblesses et statuts doit pouvoir gagner.)

## 5 décembre 2026 — Livraison d'un chapitre
- Le format de livraison doit être précis : dossier `entrees/<chapitre>/` copié depuis `entrees/_modele/`, un fichier texte par type de contenu, images et sons rangés par dossier.
- Constat : `pipeline_sprite.py` n'a qu'une animation `marche` (une direction). `SUIVI.md` J8 demande la marche en 4 directions.
