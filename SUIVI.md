> **Remplacé par la fiche interactive : double-clic sur `SUIVI.bat`.** Ce fichier reste comme archive (les tâches ont été copiées dans `suivi/plan.json`).

# Urban Gnosis — Suivi du projet

*Version 2 — 5 décembre 2026. Ce fichier remplace le planning du 24 novembre.*

## Comment utiliser ce fichier

- Une case `- [ ]` est une tâche. Quand la tâche est finie, écrivez `- [x]`.
- Claude Code coche ses propres tâches à la fin de chaque nuit. Vous cochez les vôtres.
- **(V)** = tâche pour vous (soir ou week-end). **(CC)** = tâche pour Claude Code (nuit).
- 1 jour = 1 vidéo ou 1 stream.
- Les références de contenu sont dans `GDD-urban-gnosis.md`. L'architecture est dans `workspace.dsl`. En cas de différence, `data/` a raison.

## Règles du projet

1. **Le code est fini à J6.** Après J6, le code change seulement pour corriger un bug ou pour ajouter une nouvelle primitive d'effet. Tout le reste est du contenu : fichiers JSON, images, sons.
2. **Code d'abord.** Si le code peut faire une chose, le code la fait : effets visuels, animations simples, couleurs par type, effets de zone.
3. **Production linéaire.** Vous finissez un chapitre à 100 % avant de commencer le chapitre suivant : dialogues, personnages, décor, carte, musique, bruits, test.
4. **Ordre de production :** Prologue → Ch. 1 → Ch. 2 → Ch. 3 → Ch. 4 → Ch. 5 → Datacenter → Gaz → Égouts → Finale. Les 3 mondes libres restent libres pour le joueur.
5. **Pas de changement d'histoire.** L'histoire est écrite. Si une idée nouvelle arrive, notez-la dans la section « Idées pour plus tard ».

## Vue d'ensemble

| Jours | Phase | Fini quand |
| --- | --- | --- |
| J1 | Histoire | Le GDD contient toute l'histoire. |
| J2 – J6 | Code complet | Un chapitre de test se joue du début à la fin avec des carrés de couleur. |
| J7 | Direction artistique et pipelines | Les fiches de style sont figées et les pipelines marchent sur 1 sprite et 1 morceau. |
| J8 – J9 | Prologue | Prologue fini à 100 %. |
| J10 – J11 | Ch. 1 — Centrale chaud / froid | Chapitre fini à 100 %. |
| J12 – J13 | Ch. 2 — Fontaine | Chapitre fini à 100 %. |
| J14 – J15 | Ch. 3 — Tranchée ouverte | Chapitre fini à 100 %. |
| J16 – J17 | Ch. 4 — Bassin chimique | Chapitre fini à 100 %. |
| J18 – J19 | Ch. 5 — Bureaux d'étude | Chapitre fini à 100 %. |
| J20 – J21 | Libre — Datacenter | Monde fini à 100 %. Le jeu atteint 6 mondes : la finale peut s'ouvrir. |
| J22 – J23 | Libre — Poste de détente gaz | Monde fini à 100 %. |
| J24 – J25 | Libre — Égouts | Monde fini à 100 %. |
| J26 – J27 | Finale — Hôtel de Ville | Les 3 fins se jouent avec les visuels et la musique. |
| J28 – J30 | Équilibrage, test, build | Le build Windows marche sur un PC propre. |

---

## J1 — Histoire

- [x] (V) Pitch et micro pitch
- [x] (V) 9 personnages : noms, couleurs, types, rôles, métiers
- [x] (V) Ennéagramme : numéro, mensonge sur soi, défaut, motivation, état sain
- [x] (V) Ordre des mondes (1 → 4 → 2 → 8 → 5 → 7, puis 3, 6, 9 libres)
- [x] (V) 9 pièces du vaisseau et leur problème dans la ville
- [x] (V) 9 boss et l'intérêt du Maire dans chaque monde
- [x] (V) 8 secrets en conditions de gameplay et leur compteur
- [x] (V) 3 fins et leurs conditions
- [x] (V) Spam, le cousin, et sa position sur la Terre
- [x] (V) 3 phases du Maire
- [x] (V) 9 théories des PNJ sur la peau verte
- [x] (V) Nombre de techs : 72 simples, 36 doubles, 28 triples

---

## Décisions à prendre avant J3

Le moteur de règles a besoin de ces valeurs. Elles sont « À DÉCIDER » dans le GDD.

- [x] (V) Attaque des boss : 17 ou 20 ? → réglée boss par boss dans son JSON
- [x] (V) Cible de durée des boss : 120–180 s ou 70–110 s ? → réglée boss par boss
- [x] (V) Rosie saine : roue des types autour d'elle au début du combat (règle `choisir_type_debut`)
- [x] (V) Arrêtés du Maire : durée en tours du Maire. Raphael les définit ; programmés le moment venu
- [ ] (V) Prix des potions (le jeu doit être difficile)
- [x] (V) Format des cartes : fichier texte (grille de symboles) ou Tiled (.tmj) ? → scènes Godot (.tscn) peintes dans l'éditeur, avec marqueurs

---

## J2 – J6 — Code complet
*Code J3–J6 écrit le 5 décembre 2026 : voir NIGHT_REPORT.md. Le hub (scène entre deux chapitres) et l'équipe à la queue leu leu sont faits.*

**But :** après J6, ajouter un chapitre demande seulement des fichiers JSON, des images et des sons.

### J2 — Fondations et données

- [x] (CC) Créer le projet Godot 4 et le dépôt Git
- [x] (CC) Écrire `CLAUDE.md` avec les règles du projet (couches, données, code d'abord, tests obligatoires, 1 commit par tâche)
- [x] (CC) Écrire un schéma JSON pour chaque type de contenu :
  - [x] personnages (stats, élément, rôle, passif sain)
  - [x] techs simples, doubles, triples
  - [x] primitives d'effet (liste fermée)
  - [x] statuts
  - [x] objets et distributeurs
  - [x] archétypes d'ennemis, ennemis, comportements d'IA
  - [x] boss (phases, faiblesse, attaques préparées)
  - [x] arrêtés municipaux du Maire
  - [x] chapitres (carte, rencontres, recrue, pièce, boss, musique, secret)
  - [x] secrets (compteurs et conditions)
  - [x] cartes, en scènes Godot (salles, portes, zones de dialogue, déclencheurs, coffres, câbles, embranchements, points de sauvegarde)
  - [x] dialogues, scènes, PNJ
  - [x] SMS de Spam (déclencheurs et texte)
  - [x] répliques de combat (normal, progrès, sain)
  - [x] fins
  - [x] retours (`feedback.json`)
  - [x] sons et musiques (identifiants et fichiers)
  - [x] sprites (planches, animations)
- [x] (CC) Chargeur et registre des données
- [x] (CC) Validateur Python : schémas et références croisées (un ID inconnu est une erreur)
- [x] (CC) Rechargement à chaud des données en jeu
- [x] (CC) Tests GUT en mode headless et script `run_tests`
- [x] (CC) `NIGHT_REPORT.md` : ce qui est fait, ce qui ne l'est pas, résultat des tests
- [ ] (V) Lire le rapport. Lancer le validateur sur un fichier faux pour voir l'erreur.

### J3 — Moteur de règles et simulateur

- [x] (CC) Moteur pur (GDScript `RefCounted`) : il ne connaît ni Node, ni scène, ni son
- [x] (CC) Stats, croissance par mondes finis, modificateurs (ordre unique du GDD)
- [x] (CC) Formules : dégâts, critique, éléments, zone, soin
- [x] (CC) Table des types, avec les 2 modes de Violette et le type changeant de Rosie
- [x] (CC) Jauge ATB, modes actif et attente, ordre d'un tour (9 étapes du GDD)
- [x] (CC) Commandes (même format pour le joueur et pour l'IA)
- [x] (CC) Résolveur d'effets à primitives
- [x] (CC) 12 statuts (durée, cumul, immunité)
- [x] (CC) Techs simples, doubles et triples, déblocage par mondes finis
- [x] (CC) Passifs de l'état sain
- [x] (CC) IA ennemie : comportements pondérés avec conditions
- [x] (CC) Boss : phases, attaques annoncées un tour avant, charge (secret de Jaunathan)
- [x] (CC) Arrêtés municipaux : une règle de combat change pendant N tours
- [x] (CC) Compteurs des secrets, mis à jour à chaque tour
- [x] (CC) Aléatoire injecté avec une graine
- [x] (CC) Simulateur headless : 1 000 combats, rapport (victoires, tours, durée, PV perdus)
- [ ] (V) Lancer le simulateur sur le combat de test. Lire le rapport.

### J4 — Combat à l'écran

- [x] (CC) Combat sur la carte sans transition, positions fixes
- [x] (CC) Menus : Attaque, Tech, Objet ; aperçu de la zone, du coût et de la faiblesse connue
- [x] (CC) Jauges ATB et barres de PV (ennemis sans chiffres)
- [x] (CC) Tous les retours de `feedback.json` : arrêt sur image, chiffres, secousses, textes, priorités des sons
- [x] (CC) Effets visuels par le code : 1 effet par défaut pour chaque élément × chaque forme de zone
- [x] (CC) Animations simples par le code : saut d'attaque, recul, clignotement, KO
- [x] (CC) Répliques de combat (normal, progrès, sain)
- [x] (CC) Défaite : réessayer tout de suite ; SMS de faiblesse après 3 défaites ; mode stagiaire après 5
- [x] (CC) Vitesse ×1 / ×2, curseur mémorisé, fuite par maintien (pas contre un boss)
- [x] (CC) Scène « boss vaincu → pièce → nouvelle tech » (4 s)
- [ ] (V) Jouer 3 combats de test. Écrire la liste des défauts de ressenti.

### J5 — Monde, histoire et progression

- [x] (CC) Lecture des cartes, déplacement, collisions, caméra, équipe qui suit Red
- [x] (CC) Ennemis visibles sur la carte, combats fixes qui ne reviennent pas
- [x] (CC) Objets de carte génériques : porte, coffre, PNJ, distributeur, point de sauvegarde (soin complet), objet à activer, embranchement
- [x] (CC) Compteurs de carte pour les secrets : câbles débranchés (Datacenter), chemins faciles pris (Égouts)
- [x] (CC) Dialogues et scènes lus dans les données
- [x] (CC) Téléphone : SMS de Spam, dernier SMS visible à l'écran
- [x] (CC) Carrefour : 5 mondes fixes dans l'ordre, puis 3 mondes libres ; finale ouverte à 6 mondes finis (dans le hub)
- [x] (CC) Sélection d'équipe avant un chapitre (Red + 1 recrue), recrue du chapitre ajoutée en cours de route (au hub : discuter et recruter)
- [x] (CC) Progression : mondes finis, croissance, 1 tech par monde, triples à 6 mondes
- [x] (CC) Secrets et état sain : dialogues sains, passif actif
- [x] (CC) Inventaire (9 par objet), billets, distributeur avec stock par chapitre
- [x] (CC) Sauvegarde versionnée (IDs et valeurs seulement)
- [x] (V) Jouer le chapitre de test du carrefour au boss.

### J6 — Fins, menus, audio, outils

- [x] (CC) 3 fins lues dans les données (pièces, persos sains)
- [x] (CC) Structure de la finale : équipe de 3, 3 phases du Maire, arrêtés
- [x] (CC) Écran titre, menu pause, options (volume, vitesse ATB, mode attente, touches, manette)
- [x] (CC) Bestiaire automatique (faiblesse montrée après le premier coup)
- [x] (CC) Gestionnaire audio : musique par chapitre, boucles, hiérarchie des sons
- [x] (CC) Pipeline sprite : script réduction → palette fixe → grille → planche → fichier d'animation
- [x] (CC) Pipeline musique : script de coupe en boucle et de réglage du volume
- [x] (CC) Outils de debug : aller à un chapitre, donner des pièces, rendre un perso sain, gagner un combat
- [x] (CC) Export Windows qui marche
- [x] (CC) Contenu de test complet en JSON : 1 chapitre, 3 ennemis, 1 boss, 1 secret, 1 recrue, avec des carrés de couleur
- [x] (V) **Jalon A :** jouer le chapitre de test en entier. Atteindre les 3 fins avec les outils de debug.
- [x] (V) **Le code est gelé.** Écrire la date ici : 5 décembre 2026

---

## J7 — Direction artistique et pipelines

- [x] (V) Taille des sprites → pixel art échelle Chrono Trigger : persos ≈ 16×32 (case 32×48), tuiles 16×16, écran 384×216 (GDD §14)
- [x] (V) Palette → couleurs de base pures, rouge = (1,0,0), bleu = (0,0,1)… (`data/elements.json`)
- [x] (V) Style des tuiles de la ville → pixel art réaliste
- [ ] (V) Police et cadres de l'interface (style classique Chrono Trigger, à étudier)
- [x] (V) Téléphone → pas de menu SMS : les SMS de Spam sont des dialogues normaux, portrait = un téléphone
- [ ] (V) Fiche de style Suno commune : instruments, tempo, durée des boucles (classique, époque Chrono Trigger)
- [ ] (V) Prompt d'image type pour les poses d'un personnage
- [ ] (V) Essai du pipeline sprite sur 1 pose de Red
- [ ] (V) Essai du pipeline musique sur 1 mélodie chantée
- [x] (CC) Écrire `prompts/nouveau_chapitre.md` : la tâche type de Claude Code pour un chapitre
- [ ] (V) Écrire les fiches dans `GDD-urban-gnosis.md` (sections 14, 15, 17)

---

## Modèle d'un chapitre

Chaque chapitre suit cette liste. Les sections ci-dessous la recopient avec le contenu propre au chapitre.

**Jour A — écriture, carte, décor, ennemis, musique du lieu**
**Jour B — recrue, boss, techs, intégration, test**

Un chapitre est fini à 100 % quand toutes ses cases sont cochées, y compris la case **Validé**.

---

## J8 – J9 — Prologue : Poste source

Red seul (tutoriel). Pièce : batterie de démarrage. Boss : la batterie elle-même (PV 110, Att 11, Déf 8, à régler). Pas de recrue, pas de secret.

### Écriture
- [ ] (V) Scène d'ouverture : Red au travail, premier SMS de Spam avant 30 s
- [ ] (V) Dialogues des PNJ du Poste source
- [ ] (V) Théorie du PNJ : « Il a touché un fil de terre. Le vert et jaune, ça déteint. »
- [ ] (V) SMS de Spam du prologue (histoire, objectif, aide pour le tutoriel)
- [ ] (V) Répliques de combat de Red (normal, progrès)
- [ ] (V) Scène de la batterie : Red apprend qu'il est un prince
- [ ] (V) Textes du tutoriel (attaque, tech, potion)

### Données
- [ ] (CC) Carte du Poste source (3 salles)
- [ ] (CC) Combat 1 : attaque (1 ennemi) ; combat 2 : tech (1 ennemi) ; combat 3 : potion (2 ennemis) ; puis point de soin
- [ ] (CC) 2 ennemis du prologue (JSON + IA)
- [ ] (CC) Boss : la batterie (JSON, IA, 2 phases)
- [ ] (CC) 8 techs simples de Red (Foudre)
- [ ] (CC) Distributeur et coffres du prologue

### Graphismes
- [ ] (V) Dessin final de Red (face, dos)
- [ ] (V) Poses de Red : repos, marche (4 directions), attaque, coup reçu, KO, tech, victoire
- [ ] (V) Planche de sprites de Red (pipeline)
- [ ] (V) Portrait de Red pour les dialogues
- [ ] (V) Tuiles du Poste source
- [ ] (V) Décors et objets du Poste source (transformateurs, isolateurs, pancarte « Danger de mort »)
- [ ] (V) 2 ennemis (repos, attaque, coup reçu)
- [ ] (V) Boss : la batterie
- [ ] (V) Icône de la pièce : batterie de démarrage
- [ ] (V) Interface finale : cadres, jauges, icônes des 11 éléments
- [ ] (V) Portrait de Spam : un simple téléphone (une image)
- [ ] (V) 1 ou 2 PNJ

### Audio
- [ ] (V) Musique : écran titre
- [ ] (V) Musique : carrefour
- [ ] (V) Musique : combat normal
- [ ] (V) Musique : boss
- [ ] (V) Musique : victoire
- [ ] (V) Musique : thème du Poste source
- [ ] (V) Bruits de l'interface (curseur, validation, refus, SMS reçu)
- [ ] (V) Bruits de combat communs (coup, critique, faiblesse, KO, billets)
- [ ] (V) Bruit de l'élément Foudre
- [ ] (V) Ambiance du Poste source (bourdonnement)

### Intégration et test
- [ ] (CC) Intégrer tous les sprites, tuiles, sons et musiques
- [ ] (CC) Simulation des combats du prologue et réglage
- [ ] (V) Jouer le prologue en entier. Écrire la liste des défauts.
- [ ] (CC) Corriger les défauts
- [ ] (V) **Validé :** le prologue est fini à 100 %

---

## J10 – J11 — Chapitre 1 : Centrale chaud / froid

Recrue : **Violette** (4, Thermique). Équipe : Red + Violette (2 héros). Pièce : régulateur thermique. Boss : le régulateur (alterne froid et chaud). Secret : autant d'attaques calorifiques que frigorifiques.

### Écriture
- [ ] (V) Dialogues des PNJ (moitié de la ville gelée, moitié brûlante)
- [ ] (V) Théorie du PNJ : « C'est une engelure. Ou un coup de chaud. Dans ce quartier, on ne sait jamais. »
- [ ] (V) SMS de Spam du chapitre (dont l'indice ironique du secret)
- [ ] (V) Scène de recrutement de Violette
- [ ] (V) Répliques de Violette : normal, progrès, sain
- [ ] (V) Dialogues du boss et du Maire (prix du chauffage)
- [ ] (V) Dialogues de Violette en état sain

### Données
- [ ] (CC) Carte (3 à 5 salles), 5 à 6 combats (2 ennemis par groupe), 2 points de sauvegarde
- [ ] (CC) 3 ennemis (JSON + IA)
- [ ] (CC) Boss : le régulateur (2 phases, faiblesse claire, salle chaud / froid)
- [ ] (CC) Personnage Violette (stats, 2 modes, passif « Sang-froid »)
- [ ] (CC) 8 techs simples de Violette
- [ ] (CC) Double : Red + Violette
- [ ] (CC) Secret : compteurs techs Chaud / techs Froid
- [ ] (CC) Distributeur (stock) et coffres

### Graphismes
- [ ] (V) Dessin final de Violette (face, dos)
- [ ] (V) Poses de Violette (2 teintes : froid et chaud)
- [ ] (V) Planche de sprites de Violette
- [ ] (V) Portrait de Violette
- [ ] (V) Tuiles de la centrale (côté gelé, côté brûlant)
- [ ] (V) Décors et objets (chaudière, tuyaux calorifugés, groupe froid)
- [ ] (V) 3 ennemis
- [ ] (V) Boss : le régulateur
- [ ] (V) Icône de la pièce : régulateur thermique
- [ ] (V) PNJ du chapitre

### Audio
- [ ] (V) Musique : thème de la centrale
- [ ] (V) Motif de Violette (5 à 10 s, recrutement)
- [ ] (V) Bruits des éléments Thermique froid et Thermique chaud
- [ ] (V) Ambiance de la centrale (vapeur, ventilation)

### Intégration et test
- [ ] (CC) Intégration complète
- [ ] (CC) Simulation des combats et réglage
- [ ] (V) Jouer le chapitre en entier sans le secret
- [ ] (V) Jouer le boss avec le secret. Violette devient saine.
- [ ] (CC) Corriger les défauts
- [ ] (V) **Validé :** le chapitre 1 est fini à 100 %

---

## J12 – J13 — Chapitre 2 : Fontaine / Château d'eau

Recrue : **Barbe-Bleue** (2, Eau). Équipe : Red + 1 recrue + Barbe-Bleue. Pièce : réservoir de refroidissement. Boss : l'homme-poisson. Secret : Barbe-Bleue ne soigne personne, un équipier le soigne.

### Écriture
- [ ] (V) Dialogues des PNJ (place inondée)
- [ ] (V) Théorie du PNJ : « Il boit l'eau de la fontaine. Regardez les statues : elles sont vertes aussi. »
- [ ] (V) SMS de Spam du chapitre (dont l'indice du secret)
- [ ] (V) Scène de recrutement de Barbe-Bleue
- [ ] (V) Répliques de Barbe-Bleue : normal, progrès, sain
- [ ] (V) Dialogues du boss et du Maire (ami des assurances)
- [ ] (V) Dialogues de Barbe-Bleue en état sain

### Données
- [ ] (CC) Carte, 5 à 6 combats, 2 points de sauvegarde
- [ ] (CC) 3 ennemis (JSON + IA)
- [ ] (CC) Boss : l'homme-poisson
- [ ] (CC) Personnage Barbe-Bleue (passif « Savoir recevoir »)
- [ ] (CC) 8 techs simples de Barbe-Bleue
- [ ] (CC) Double : Red + Barbe-Bleue
- [ ] (CC) Double : Violette + Barbe-Bleue
- [ ] (CC) Triple : Red + Violette + Barbe-Bleue
- [ ] (CC) Secret : soins lancés par Barbe-Bleue = 0, soins reçus ≥ 1
- [ ] (CC) Distributeur et coffres

### Graphismes
- [ ] (V) Dessin final de Barbe-Bleue
- [ ] (V) Poses et planche de Barbe-Bleue
- [ ] (V) Portrait de Barbe-Bleue
- [ ] (V) Tuiles de la place inondée et du château d'eau
- [ ] (V) Décors et objets (fontaine Wallace, pompe, vannes)
- [ ] (V) 3 ennemis
- [ ] (V) Boss : l'homme-poisson
- [ ] (V) Icône de la pièce : réservoir
- [ ] (V) PNJ du chapitre

### Audio
- [ ] (V) Musique : thème de la fontaine
- [ ] (V) Motif de Barbe-Bleue
- [ ] (V) Bruit de l'élément Eau
- [ ] (V) Ambiance (eau qui coule, éclaboussures)

### Intégration et test
- [ ] (CC) Intégration complète
- [ ] (CC) Simulation et réglage
- [ ] (V) Jouer le chapitre sans le secret
- [ ] (V) Jouer le boss avec le secret
- [ ] (CC) Corriger les défauts
- [ ] (V) **Validé :** le chapitre 2 est fini à 100 %

---

## J14 – J15 — Chapitre 3 : Tranchée ouverte

Recrue : **Blanchard** (8, Travaux). Pièce : plaque de coque. Boss : la troupe de maçons. Secret : Blanchard est mis KO, puis un équipier le relève.

### Écriture
- [ ] (V) Dialogues des PNJ (chantier ouvert depuis 1926)
- [ ] (V) Théorie du PNJ : « Il a dormi sur un tracé de chantier. La peinture de marquage, ça ne part pas. »
- [ ] (V) SMS de Spam du chapitre
- [ ] (V) Scène de recrutement de Blanchard
- [ ] (V) Répliques de Blanchard : normal, progrès, sain
- [ ] (V) Dialogues du boss et du Maire (marché public)
- [ ] (V) Dialogues de Blanchard en état sain

### Données
- [ ] (CC) Carte, 5 à 6 combats, 2 points de sauvegarde
- [ ] (CC) 3 ennemis (JSON + IA)
- [ ] (CC) Boss : la troupe de maçons (boss de groupe)
- [ ] (CC) Personnage Blanchard (passif « Se relever »)
- [ ] (CC) 8 techs simples de Blanchard
- [ ] (CC) Double : Red + Blanchard
- [ ] (CC) Double : Violette + Blanchard
- [ ] (CC) Double : Barbe-Bleue + Blanchard
- [ ] (CC) Triple : Red + Violette + Blanchard
- [ ] (CC) Triple : Red + Barbe-Bleue + Blanchard
- [ ] (CC) Secret : KO de Blanchard ≥ 1, réanimations de Blanchard ≥ 1
- [ ] (CC) Distributeur et coffres

### Graphismes
- [ ] (V) Dessin final de Blanchard
- [ ] (V) Poses et planche de Blanchard
- [ ] (V) Portrait de Blanchard
- [ ] (V) Tuiles de la tranchée et de la rue en travaux
- [ ] (V) Décors et objets (barrières Heras, cônes, mini-pelle, grillage avertisseur)
- [ ] (V) 3 ennemis
- [ ] (V) Boss : la troupe de maçons
- [ ] (V) Icône de la pièce : plaque de coque
- [ ] (V) PNJ du chapitre

### Audio
- [ ] (V) Musique : thème de la tranchée
- [ ] (V) Motif de Blanchard
- [ ] (V) Bruit de l'élément Travaux
- [ ] (V) Ambiance (marteau-piqueur, moteur)

### Intégration et test
- [ ] (CC) Intégration complète
- [ ] (CC) Simulation et réglage
- [ ] (V) Jouer le chapitre sans le secret
- [ ] (V) Jouer le boss avec le secret
- [ ] (CC) Corriger les défauts
- [ ] (V) **Validé :** le chapitre 3 est fini à 100 %

---

## J16 – J17 — Chapitre 4 : Bassin chimique

Recrue : **« Le Roux »** (5, Chimie). Pièce : réacteur. Boss : le patron de l'usine. Secret : aucune analyse ; Le Roux donne le dernier coup au contact ; le boss ne meurt pas du poison.

### Écriture
- [ ] (V) Dialogues des PNJ (le « détachant »)
- [ ] (V) Théorie du PNJ : « Il utilise notre détachant. Aucun lien avec l'usine. »
- [ ] (V) SMS de Spam du chapitre
- [ ] (V) Scène de recrutement de Le Roux
- [ ] (V) Répliques de Le Roux : normal, progrès, sain
- [ ] (V) Dialogues du boss et du Maire (« Les habitants sont contents et fiers de cette usine ! »)
- [ ] (V) Dialogues de Le Roux en état sain (il dit son vrai prénom)

### Données
- [ ] (CC) Carte, 5 à 6 combats, 2 points de sauvegarde
- [ ] (CC) 3 ennemis (JSON + IA)
- [ ] (CC) Boss : le patron de l'usine
- [ ] (CC) Personnage Le Roux (passif « Au contact »)
- [ ] (CC) 8 techs simples de Le Roux (dont Analyse)
- [ ] (CC) Double : Red + Le Roux
- [ ] (CC) Double : Violette + Le Roux
- [ ] (CC) Double : Barbe-Bleue + Le Roux
- [ ] (CC) Double : Blanchard + Le Roux
- [ ] (CC) Triple : Red + Violette + Le Roux
- [ ] (CC) Triple : Red + Barbe-Bleue + Le Roux
- [ ] (CC) Triple : Red + Blanchard + Le Roux
- [ ] (CC) Secret : analyses = 0, dernier coup = Le Roux au contact, pas par le poison
- [ ] (CC) Distributeur et coffres

### Graphismes
- [ ] (V) Dessin final de Le Roux
- [ ] (V) Poses et planche de Le Roux (avec et sans combinaison)
- [ ] (V) Portrait de Le Roux
- [ ] (V) Tuiles de l'usine et du bassin
- [ ] (V) Décors et objets (cuves, pictogrammes, douche de sécurité)
- [ ] (V) 3 ennemis
- [ ] (V) Boss : le patron de l'usine
- [ ] (V) Icône de la pièce : réacteur
- [ ] (V) PNJ du chapitre

### Audio
- [ ] (V) Musique : thème du bassin chimique
- [ ] (V) Motif de Le Roux
- [ ] (V) Bruit de l'élément Chimie
- [ ] (V) Ambiance (bulles, machines)

### Intégration et test
- [ ] (CC) Intégration complète
- [ ] (CC) Simulation et réglage
- [ ] (V) Jouer le chapitre sans le secret
- [ ] (V) Jouer le boss avec le secret
- [ ] (CC) Corriger les défauts
- [ ] (V) **Validé :** le chapitre 4 est fini à 100 %

---

## J18 – J19 — Chapitre 5 : Bureaux d'étude

Recrue : **Rosie** (7, Multimodal). Pièce : ordinateur de navigation. Boss : l'agent IA des bureaux. Secret : Rosie garde un seul type jusqu'à la fin du boss, avec un stock limité de potions d'ignorance.

### Écriture
- [ ] (V) Dialogues des PNJ (plans qui se contredisent)
- [ ] (V) Théorie du PNJ : « Erreur d'impression. Il est sorti sans cartouche magenta. »
- [ ] (V) SMS de Spam du chapitre
- [ ] (V) Scène de recrutement de Rosie
- [ ] (V) Répliques de Rosie : normal, progrès, sain
- [ ] (V) Dialogues du boss et du Maire (comptes cachés)
- [ ] (V) Dialogues de Rosie en état sain

### Données
- [ ] (CC) Carte, 5 à 6 combats, 2 points de sauvegarde
- [ ] (CC) 3 ennemis (JSON + IA)
- [ ] (CC) Boss : l'agent IA
- [ ] (CC) Personnage Rosie (type changeant, passif « Tenir une chose »)
- [ ] (CC) 8 techs simples de Rosie (1 par autre élément)
- [ ] (CC) Double : Red + Rosie
- [ ] (CC) Double : Violette + Rosie
- [ ] (CC) Double : Barbe-Bleue + Rosie
- [ ] (CC) Double : Blanchard + Rosie
- [ ] (CC) Double : Le Roux + Rosie
- [ ] (CC) Triple : Red + Violette + Rosie
- [ ] (CC) Triple : Red + Barbe-Bleue + Rosie
- [ ] (CC) Triple : Red + Blanchard + Rosie
- [ ] (CC) Triple : Red + Le Roux + Rosie
- [ ] (CC) Secret : changements de type de Rosie = 0 ; stock de potions d'ignorance dans la carte
- [ ] (CC) Distributeur et coffres

### Graphismes
- [ ] (V) Dessin final de Rosie
- [ ] (V) Poses et planche de Rosie
- [ ] (V) Portrait de Rosie
- [ ] (V) Tuiles des bureaux (open space années 80)
- [ ] (V) Décors et objets (tables à dessin, traceurs, plans)
- [ ] (V) 3 ennemis
- [ ] (V) Boss : l'agent IA
- [ ] (V) Icône de la pièce : ordinateur de navigation
- [ ] (V) PNJ du chapitre

### Audio
- [ ] (V) Musique : thème des bureaux
- [ ] (V) Motif de Rosie
- [ ] (V) Bruit de l'élément Multimodal
- [ ] (V) Ambiance (imprimantes, téléphones)

### Intégration et test
- [ ] (CC) Intégration complète
- [ ] (CC) Simulation et réglage
- [ ] (V) Jouer le chapitre sans le secret
- [ ] (V) Jouer le boss avec le secret
- [ ] (CC) Corriger les défauts
- [ ] (V) **Validé :** le chapitre 5 est fini à 100 %

---

## J20 – J21 — Monde libre : Datacenter

Recrue : **Olivier** (3, Fibre). Pièce : antenne. Boss : l'antenne (accro aux écrans). Secret : le joueur débranche tous les câbles cachés de la carte.

### Écriture
- [ ] (V) Dialogues des PNJ (internet très rapide)
- [ ] (V) Théorie du PNJ : « C'est un filtre. Ma nièce a le même sur ses photos. »
- [ ] (V) SMS de Spam du monde (l'antenne envoie ses SMS : ils arrivent en désordre)
- [ ] (V) Scène de recrutement d'Olivier
- [ ] (V) Répliques d'Olivier : normal, progrès, sain
- [ ] (V) Dialogues du boss et du Maire (c'est lui qui regarde tout)
- [ ] (V) Dialogues d'Olivier en état sain

### Données
- [ ] (CC) Carte, 5 à 6 combats, 2 points de sauvegarde, câbles cachés
- [ ] (CC) 3 ennemis (JSON + IA)
- [ ] (CC) Boss : l'antenne
- [ ] (CC) Personnage Olivier (passif « Travail fini »)
- [ ] (CC) 8 techs simples d'Olivier
- [ ] (CC) Double : Red + Olivier
- [ ] (CC) Double : Violette + Olivier
- [ ] (CC) Double : Barbe-Bleue + Olivier
- [ ] (CC) Double : Blanchard + Olivier
- [ ] (CC) Double : Le Roux + Olivier
- [ ] (CC) Double : Rosie + Olivier
- [ ] (CC) Triple : Red + Violette + Olivier
- [ ] (CC) Triple : Red + Barbe-Bleue + Olivier
- [ ] (CC) Triple : Red + Blanchard + Olivier
- [ ] (CC) Triple : Red + Le Roux + Olivier
- [ ] (CC) Triple : Red + Rosie + Olivier
- [ ] (CC) Secret : câbles débranchés = total de la carte
- [ ] (CC) Distributeur et coffres

### Graphismes
- [ ] (V) Dessin final d'Olivier
- [ ] (V) Poses et planche d'Olivier
- [ ] (V) Portrait d'Olivier
- [ ] (V) Tuiles du datacenter
- [ ] (V) Décors et objets (baies, câbles, pylône)
- [ ] (V) 3 ennemis
- [ ] (V) Boss : l'antenne
- [ ] (V) Icône de la pièce : antenne
- [ ] (V) PNJ du monde

### Audio
- [ ] (V) Musique : thème du datacenter
- [ ] (V) Motif d'Olivier
- [ ] (V) Bruit de l'élément Fibre
- [ ] (V) Ambiance (ventilateurs, bips)

### Intégration et test
- [ ] (CC) Intégration complète
- [ ] (CC) Simulation et réglage
- [ ] (V) Jouer le monde sans le secret
- [ ] (V) Jouer le monde avec le secret
- [ ] (V) Vérifier que la finale s'ouvre à 6 mondes finis
- [ ] (CC) Corriger les défauts
- [ ] (V) **Validé :** le Datacenter est fini à 100 %

---

## J22 – J23 — Monde libre : Poste de détente gaz

Recrue : **Jaunathan** (6, Gaz). Pièce : propulseur. Boss : le terroriste (« Le propulseur m'a parlé »). Secret : l'équipe n'agit pas pendant les 3 tours de charge du boss.

### Écriture
- [ ] (V) Dialogues des PNJ (quartier évacué depuis 100 ans)
- [ ] (V) Théorie du PNJ : « C'est la nausée. Avec l'odeur du gaz, tout le monde est un peu vert ici. »
- [ ] (V) SMS de Spam du monde
- [ ] (V) Scène de recrutement de Jaunathan
- [ ] (V) Répliques de Jaunathan : normal, progrès, sain
- [ ] (V) Dialogues du boss et du Maire (pas de vagues)
- [ ] (V) Dialogues de Jaunathan en état sain

### Données
- [ ] (CC) Carte, 5 à 6 combats, 2 points de sauvegarde
- [ ] (CC) 3 ennemis (JSON + IA)
- [ ] (CC) Boss : le terroriste (charge de 3 tours)
- [ ] (CC) Personnage Jaunathan (techs explosives à 10 % des PV, passif « Calme »)
- [ ] (CC) 8 techs simples de Jaunathan
- [ ] (CC) Double : Red + Jaunathan
- [ ] (CC) Double : Violette + Jaunathan
- [ ] (CC) Double : Barbe-Bleue + Jaunathan
- [ ] (CC) Double : Blanchard + Jaunathan
- [ ] (CC) Double : Le Roux + Jaunathan
- [ ] (CC) Double : Rosie + Jaunathan
- [ ] (CC) Double : Olivier + Jaunathan
- [ ] (CC) Triple : Red + Violette + Jaunathan
- [ ] (CC) Triple : Red + Barbe-Bleue + Jaunathan
- [ ] (CC) Triple : Red + Blanchard + Jaunathan
- [ ] (CC) Triple : Red + Le Roux + Jaunathan
- [ ] (CC) Triple : Red + Rosie + Jaunathan
- [ ] (CC) Triple : Red + Olivier + Jaunathan
- [ ] (CC) Secret : actions pendant la charge = 0
- [ ] (CC) Distributeur et coffres

### Graphismes
- [ ] (V) Dessin final de Jaunathan
- [ ] (V) Poses et planche de Jaunathan
- [ ] (V) Portrait de Jaunathan
- [ ] (V) Tuiles du poste de détente et du quartier évacué
- [ ] (V) Décors et objets (tuyaux jaunes, vannes, panneaux ATEX)
- [ ] (V) 3 ennemis
- [ ] (V) Boss : le terroriste
- [ ] (V) Icône de la pièce : propulseur
- [ ] (V) PNJ du monde

### Audio
- [ ] (V) Musique : thème du poste de détente
- [ ] (V) Motif de Jaunathan
- [ ] (V) Bruit de l'élément Gaz
- [ ] (V) Ambiance (sifflement de gaz, silence du quartier vide)

### Intégration et test
- [ ] (CC) Intégration complète
- [ ] (CC) Simulation et réglage
- [ ] (V) Jouer le monde sans le secret
- [ ] (V) Jouer le boss avec le secret
- [ ] (CC) Corriger les défauts
- [ ] (V) **Validé :** le Poste de détente gaz est fini à 100 %

---

## J24 – J25 — Monde libre : Égouts / Grand Collecteur

Recrue : **Brunehilde** (9, Boue). Pièce : train d'atterrissage. Boss : l'armée de rats. Secret : le joueur prend toujours le chemin boueux qui remonte le courant.

### Écriture
- [ ] (V) Dialogues des PNJ (l'odeur)
- [ ] (V) Théorie du PNJ : « Il est très propre, en fait. C'est nous qui sommes marron. »
- [ ] (V) SMS de Spam du monde
- [ ] (V) Scène de recrutement de Brunehilde
- [ ] (V) Répliques de Brunehilde : normal, progrès, sain
- [ ] (V) Dialogues du boss et du Maire (rats de compagnie)
- [ ] (V) Dialogues de Brunehilde en état sain

### Données
- [ ] (CC) Carte avec embranchements (chemin facile / chemin boueux), 5 à 6 combats, 2 points de sauvegarde
- [ ] (CC) 3 ennemis (JSON + IA)
- [ ] (CC) Boss : l'armée de rats (boss de groupe)
- [ ] (CC) Personnage Brunehilde (passif « Dire non »)
- [ ] (CC) 8 techs simples de Brunehilde
- [ ] (CC) Double : Red + Brunehilde
- [ ] (CC) Double : Violette + Brunehilde
- [ ] (CC) Double : Barbe-Bleue + Brunehilde
- [ ] (CC) Double : Blanchard + Brunehilde
- [ ] (CC) Double : Le Roux + Brunehilde
- [ ] (CC) Double : Rosie + Brunehilde
- [ ] (CC) Double : Olivier + Brunehilde
- [ ] (CC) Double : Jaunathan + Brunehilde
- [ ] (CC) Triple : Red + Violette + Brunehilde
- [ ] (CC) Triple : Red + Barbe-Bleue + Brunehilde
- [ ] (CC) Triple : Red + Blanchard + Brunehilde
- [ ] (CC) Triple : Red + Le Roux + Brunehilde
- [ ] (CC) Triple : Red + Rosie + Brunehilde
- [ ] (CC) Triple : Red + Olivier + Brunehilde
- [ ] (CC) Triple : Red + Jaunathan + Brunehilde
- [ ] (CC) Secret : chemins faciles pris = 0
- [ ] (CC) Distributeur et coffres

### Graphismes
- [ ] (V) Dessin final de Brunehilde
- [ ] (V) Poses et planche de Brunehilde
- [ ] (V) Portrait de Brunehilde
- [ ] (V) Tuiles des égouts (galerie propre, chemin boueux)
- [ ] (V) Décors et objets (bouchon de graisse, échelons, wagon-vanne)
- [ ] (V) 3 ennemis
- [ ] (V) Boss : l'armée de rats
- [ ] (V) Icône de la pièce : train d'atterrissage
- [ ] (V) PNJ du monde

### Audio
- [ ] (V) Musique : thème des égouts
- [ ] (V) Motif de Brunehilde
- [ ] (V) Bruit de l'élément Boue
- [ ] (V) Ambiance (gouttes, courant, couinements)

### Intégration et test
- [ ] (CC) Intégration complète
- [ ] (CC) Simulation et réglage
- [ ] (V) Jouer le monde sans le secret
- [ ] (V) Jouer le monde avec le secret
- [ ] (V) Vérifier le compte final : 72 techs simples, 36 doubles, 28 triples
- [ ] (CC) Corriger les défauts
- [ ] (V) **Validé :** les Égouts sont finis à 100 %

---

## J26 – J27 — Finale : Hôtel de Ville

Équipe : Red + 2 recrues. Boss : le Maire en 3 phases (le Maire et ses sbires, le mécha-Maire, l'IA derrière le Maire). Red devient sain au début de la finale si les 8 autres le sont.

### Écriture
- [ ] (V) Dialogues des PNJ de l'Hôtel de Ville
- [ ] (V) SMS de Spam de la finale (dont la dernière consigne)
- [ ] (V) Scène de révélation : le décollage détruit la Terre (choisir le moment)
- [ ] (V) Dialogues du Maire, phase par phase
- [ ] (V) Liste des arrêtés municipaux et leur texte
- [ ] (V) Répliques de Red en état sain
- [ ] (V) Scène de désobéissance de Red (fin 3)
- [ ] (V) Textes des 3 fins
- [ ] (V) Crédits

### Données
- [ ] (CC) Carte de l'Hôtel de Ville
- [ ] (CC) 3 ennemis (agents municipaux, JSON + IA)
- [ ] (CC) Le Maire : 3 phases, sbires, arrêtés municipaux
- [ ] (CC) Secret de Red : 8 persos sains au début de la finale
- [ ] (CC) Scènes des 3 fins et assemblage du vaisseau selon les pièces

### Graphismes
- [ ] (V) Tuiles de l'Hôtel de Ville
- [ ] (V) Décors (salle du conseil, escalier d'honneur, Marianne)
- [ ] (V) 3 ennemis (agents municipaux)
- [ ] (V) Le Maire, ses sbires
- [ ] (V) Le mécha-Maire
- [ ] (V) L'IA derrière le Maire
- [ ] (V) Le vaisseau assemblé (et ses versions incomplètes)
- [ ] (V) Images fixes des 3 fins (3 à 4 par fin)
- [ ] (V) Portrait du Maire
- [ ] (V) Portrait ou icône de Spam

### Audio
- [ ] (V) Musique : thème de l'Hôtel de Ville
- [ ] (V) Musique : combat du Maire
- [ ] (V) Musique : fin triste (fins 1 et 2)
- [ ] (V) Musique : fin heureuse (fin 3)
- [ ] (V) Musique : crédits
- [ ] (V) Bruits des arrêtés municipaux et du mécha-Maire

### Intégration et test
- [ ] (CC) Intégration complète
- [ ] (CC) Simulation du Maire avec plusieurs équipes
- [ ] (V) Gagner contre le Maire avec 2 équipes différentes
- [ ] (V) Atteindre la fin 1
- [ ] (V) Atteindre la fin 2
- [ ] (V) Atteindre la fin 3
- [ ] (CC) Corriger les défauts
- [ ] (V) **Validé :** la finale est finie à 100 %

---

## J28 – J30 — Équilibrage, test, build

### J28 — Équilibrage
- [ ] (CC) Simulation de tous les combats du jeu, rapport complet
- [ ] (CC) Réglage : aucun combat impossible, aucun combat trop facile
- [ ] (V) Jouer la première moitié du jeu. Écrire la liste des défauts.
- [ ] (CC) Corriger les défauts

### J29 — Test complet
- [ ] (V) Jouer la deuxième moitié, avec un autre ordre de mondes libres et une autre équipe
- [ ] (V) Tester la sauvegarde à chaque chapitre
- [ ] (V) Tester la manette et les options
- [ ] (CC) Corriger les défauts
- [ ] (V) La liste des défauts bloquants est vide

### J30 — Build
- [ ] (CC) Build Windows final
- [ ] (CC) Étiquette de version 1.0 dans Git
- [ ] (V) Tester le build sur un PC propre
- [ ] (V) Captures d'écran et courte description du jeu
- [ ] (V) **Jalon final :** le jeu est fini

---

## Idées pour plus tard

Notez ici les idées qui arrivent pendant la production. Elles n'entrent pas dans les 30 jours.

- 
