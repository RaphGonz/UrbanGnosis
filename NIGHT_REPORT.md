# Décisions de Raphael — 6 décembre 2026 (direction artistique)
- **Prix des potions** : 5 / 10 / 20 (petit, grand, total ; réveil 10, réveil total 20). Provisoires, `a_regler`.
- **Boss** (attaque, durée) : Raphael règle par ses tests. Pas Claude.
- **Violette** : une seule planche. Changement de mode = particules + lumière de la couleur du type (`feedback.json`, `type_change` ; `vue_combat.gd`, `_changement_type`).
- **Ennemis et boss** : poses `pret` (idle) et `attaque`, de face et de dos. Le suivi demande ces 4 dossiers ; sans pose de côté, `Visuel` prend le dos si la cible est plus haut, la face sinon.

# Décisions de Raphael — 5 décembre 2026 (suite)
- **Jalon A validé**, code gelé le 5 décembre 2026.
- **Rosie saine** : la roue des types suffit, pas de menu de choix.
- **Arrêtés du Maire** : durée comptée en tours du Maire. Validé.
- **Palette** : rose #ff80c0, marron #804000, gris #808080 confirmés.
- Prix des potions, attaque et durées cibles des boss : Raphael les fixera plus tard (pas Claude Code).

# Mise à jour — 5 décembre 2026 (décisions de Raphael)
- **Écran** : 384×216 (échelle Chrono Trigger, 16:9), agrandi par un entier, pixels nets (`project.godot`). La caméra est donc plus proche.
- **Silhouettes de remplacement** : persos et PNJ 16×32, ennemis 16 à 64 (`feedback.json`, `tailles_silhouette`).
- **Palette** : couleurs de base pures dans `elements.json` (rose = #ff80c0, marron = #804000, gris = #808080 : à changer si tu préfères).
- **Pipeline sprite** : `--taille 32x48` (cases non carrées).
- **Rosie saine** : nouvelle règle `choisir_type_debut` (schémas, `CLAUDE.md`). Au début du combat, roue des types autour d'elle ; elle garde ensuite son type (`bloquer_changement_type` dans son passif). Liste des types : `"types"` sur la règle, sinon tous sauf le neutre. Test GUT ajouté.
- Boss et ennemis : réglés un par un dans leur JSON (plus de valeur globale à décider).
- `sh outils/lancer_tests.sh` : TOUT EST VERT (GUT 50/50).

# NIGHT_REPORT — 5 décembre 2026 (J3 → J6 : code complet)

## En bref
Le code de J3 à J6 est écrit et testé. Tu peux maintenant faire le jeu avec des JSON, des images, des musiques et des scènes Godot : voir **`MODE_EMPLOI.md`**.
Demandes du jour intégrées : **hub** entre deux chapitres (discuter, recruter les partenaires, choisir le chapitre) et **équipe à la queue leu leu** derrière le protagoniste.

## Fait
- **J3 Moteur pur** (`src/regles/`, `RefCounted`, sans Node) : formules (un seul module), stats + croissance + pipeline unique des modificateurs, table des types (modes de Violette, type changeant de Rosie), jauge ATB (actif / attente) et les 9 étapes du tour, Commandes (joueur = IA), résolveur des 9 primitives, 12 statuts (durée, cumul, immunité), techs simples / doubles / triples et déblocage, passifs sains, IA pondérée avec conditions, boss (phases, attaques annoncées, charge), arrêtés (statuts de portée combat ; le passif de Red les ignore), compteurs des secrets, aléatoire à graine, progression, économie, sauvegarde versionnée. Aucun ID en dur : les IDs système sont dans `balance.json`, `regles`.
- **Simulateur** : `godot --headless -s outils/simuler_combat.gd -- 1000`.
- **J4 Combat à l'écran** : sur la carte sans transition, positions de `formation.tscn` ; menus Attaque / Tech / Objet / Mode / Attendre ; aperçu de la zone, du coût et de la faiblesse connue ; jauges, PV des ennemis sans chiffres ; retours de `feedback.json` (arrêt sur image, chiffres, secousses, textes, sons par hiérarchie) ; effet visuel par élément × zone ; animations simples ; répliques normal / progrès / sain ; défaite → réessayer, SMS d'aide, mode stagiaire ; vitesse ×2, curseur mémorisé, fuite par maintien ; écran pièce + tech.
- **J5 Monde** : cartes `.tscn` (déplacement, collisions, caméra, suiveurs), ennemis visibles qui ne reviennent pas, 15 marqueurs (dont `boss`, `recrue`, `perso`, `carrefour`), compteurs de carte, scènes et PNJ, téléphone (SMS), hub, progression, secrets et état sain, inventaire et distributeur, sauvegarde.
- **J6** : 3 fins, finale (3 phases, arrêtés), écran titre, pause, options (volumes, vitesse, mode ATB, plein écran, touches), bestiaire, audio, pipelines sprite et musique, menu debug (F1), export Windows (`build/UrbanGnosis.exe`, modèles d'export 4.7.2 installés), contenu de test complet (`chapitre.test` : 3 ennemis, 1 boss, techs, secret, recrue, carte `cartes/test.tscn`).
- **Hub de départ** : `cartes/hub.tscn` (carrefour, sauvegarde, un marqueur `perso` par recrue). À décorer.

## Résultats
- `sh outils/lancer_tests.sh` : **TOUT EST VERT** — données valides, 0 script en échec, tests GUT 49/49, test de fumée OK (hub → chapitre de test → 2 combats → coffre → recrue → boss → pièce → hub → sauvegarde relue).
- Captures vérifiées à l'œil (hub, carte, menu de combat, double tech) avec `tests/fumee/captures.tscn`.
- L'exécutable exporté démarre et lit `data/`.
- Simulation (200 combats par cas) : tous les cas **hors cible**. Le contenu est provisoire (prologue : une seule attaque ; chapitre de test volontairement facile). À refaire quand les vraies techs et les vrais ennemis existeront.

| Cas | Victoire | Tours/héros | Durée | PV perdus |
|---|---|---|---|---|
| prologue, groupe 1 | 100 % | 3,9 | 17 s | 29 % |
| prologue, groupe 3 | 100 % | 6,1 | 30 s | 63 % |
| prologue, boss | 100 % | 10,8 | 50 s | 69 % |
| test, boss | 100 % | 7,3 | 54 s | 18 % |

## Décisions à prendre
1. **Rosie saine** (« elle choisit son type au début du combat ») : aujourd'hui, son type choisi = son type au début du combat. Faut-il un menu de choix ? Si oui, donne-lui une liste `"modes"` dans `personnages.json` (comme Violette) : le menu Mode s'en sert déjà.
2. **Durée simulée** = temps ATB + 1,5 s par action (`balance.json`, `simulation.secondes_par_action`, `a_regler`). À ajuster après avoir chronométré un vrai combat.
3. **Arrêtés du Maire** : ce sont des statuts de portée combat posés par ses techs. Leur durée se compte en tours du Maire. D'accord ?
4. **Manette** : les boutons par défaut marchent ; seul le clavier se change dans Options → Touches.
5. **Nombres JSON** lus en `float` par Godot : le code convertit là où il faut (inchangé).
6. Toujours en attente (J7) : taille des sprites, palette (`couleur_rgb` des éléments est provisoire).

## Reste pour toi (V)
- Lire `MODE_EMPLOI.md`, jouer le chapitre de test (F5 → Nouvelle partie → carrefour → Lieu de test ; F1 pour le debug).
- Jalon A : atteindre les 3 fins avec le menu debug.
- Décorer `cartes/hub.tscn`, puis commencer le prologue (J8).
