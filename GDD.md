# Urban Gnosis — Game Design Document

*Version 1.0 — 29 novembre 2026. Les tableaux de ce document sont générés depuis `data/`. En cas de différence, `data/` a raison.*

## 1. Présentation

### 1.1 Pitch
**Chrono Trigger × Paper Mario × Kaamelott.** Un RPG absurde dans les réseaux d'une ville française, où chaque couleur de grillage avertisseur (NF P 98-332) est un élément de combat.

Red est un agent de mairie à la peau verte. Personne ne s'en étonne vraiment. Un jour, il reçoit un SMS de Spam, un cousin éloigné qui a essayé tous les numéros de la Terre pendant 100 ans : Red est un prince extraterrestre. Son vaisseau s'est écrasé il y a 100 ans et ses 9 pièces sont dispersées dans la ville. Chaque pièce est devenue un problème que tout le monde trouve normal. Red récupère les pièces avec 8 collègues des réseaux, un par couleur. Le Maire refuse le décollage, car il a peur que l'on trouve ses détournements de fonds. Et le décollage prend toute l'énergie de la Terre. Spam s'en moque. Red, lui, s'est attaché à ces vulgaires humains.

### 1.2 Genre et plateforme
RPG au tour par tour avec jauge ATB. Godot 4, GDScript, PC (Windows). Clavier et manette.

### 1.3 Inspirations
| Référence | Ce qu'on reprend | Ce qui change |
|---|---|---|
| Chrono Trigger | ATB, positions fixes, combat sur la carte sans transition, techs doubles et triples | Pas d'XP, 2 états de personnalité par perso |
| Paper Mario | Structure linéaire : 1 chapitre = 1 recrue = 1 pièce | 3 mondes libres et 3 fins |
| Kaamelott | Dialogues courts et absurdes | — |
| Undertale | Les combats ne rapportent que de l'argent ; tout passe par les persos et l'histoire | Pas de système de pitié |

### 1.4 Durée
Prologue + 8 mondes de 30 minutes + finale : environ 5 heures.

## 2. Boucle de jeu

### 2.1 Structure
| Ordre | N° | Recrue | Lieu | Pièce | Problème dans la ville depuis 100 ans | Boss |
|---|---|---|---|---|---|---|
| prologue | 1 | Red | Poste source | Batterie de démarrage | Elle sert de transformateur. Le quartier a des coupures chaque jour à la même heure. | La batterie de démarrage |
| 1 | 4 | Violette | Centrale chaud / froid | Régulateur thermique | Il est bloqué dans le réseau de chaleur. Une moitié de la ville gèle et l'autre moitié brûle. | Le régulateur |
| 2 | 2 | Barbe-Bleue | Fontaine / Château d'eau | Réservoir de refroidissement | La fontaine coule sans arrêt et inonde la place. La mairie a construit la fontaine autour de la fuite. | L'homme-poisson |
| 3 | 8 | Blanchard | Tranchée ouverte | Plaque de coque | Elle est sous la rue. Aucun outil ne la coupe. Le chantier est ouvert depuis 1926. | La troupe de maçons |
| 4 | 5 | « Le Roux » | Bassin chimique | Réacteur | Il fuit un liquide inconnu dans le bassin. L'usine vend ce liquide comme détachant. | Le patron de l'usine |
| 5 | 7 | Rosie | Bureaux d'étude | Ordinateur de navigation | Il imprime des plans sans arrêt. Tous les plans de la ville viennent de lui et ils se contredisent. | L'agent IA des bureaux |
| libre | 3 | Olivier | Datacenter | Antenne | Elle donne à la ville un débit internet très élevé. Elle envoie aussi les SMS du contact. | L'antenne |
| libre | 6 | Jaunathan | Poste de détente gaz | Propulseur | Il sert de vanne de gaz. Tout le monde croit qu'il va exploser. Le quartier est évacué depuis 100 ans. | Le terroriste |
| libre | 9 | Brunehilde | Les égouts / Grand Collecteur | Train d'atterrissage | Il bouche le collecteur. Un bouchon de graisse s'est formé autour. Les habitants ont appris à vivre avec l'odeur. | L'armée de rats |
| finale | 1 | — | Hôtel de Ville | — | — | Le Maire |

Le joueur finit les 5 mondes fixes, puis au moins 1 monde libre, pour ouvrir l'Hôtel de Ville (6 mondes finis).

### 2.2 Boucle principale
```
hub : discuter, recruter les partenaires, choisir le chapitre
   -> explorer le monde -> combats fixes (billets) -> distributeur (potions)
   -> point de sauvegarde (soin complet) -> boss -> pièce + tech pour toute l'équipe -> retour au hub
```
**Hub.** La transition entre deux chapitres se fait dans une scène à part, le hub. On y parle aux persos déjà recrutés et on choisit le ou les partenaires du chapitre suivant (voir §2.3), puis on choisit le chapitre au carrefour.

**Sur la carte**, l'équipe suit le protagoniste à la queue leu leu.
En parallèle, le joueur peut réussir le secret de la recrue. Il ne le voit pas comme une quête.

### 2.3 Équipe
Prologue : Red seul (tutoriel). Chapitre 1 : 2 héros. Ensuite : 3 héros (Red + 1 recrue choisie + la recrue du monde). Finale : Red + 2 recrues. Pas de changement d'équipe pendant un combat. Les partenaires se choisissent au hub ; la recrue du monde rejoint l'équipe en cours de route (marqueur `recrue` sur la carte).

### 2.4 Ordre d'un tour (ATB)
1. Les jauges avancent (en mode attente, elles s'arrêtent quand un sous-menu est ouvert).
2. Jauge pleine : les statuts « début de tour » s'appliquent.
3. Si l'unité est paralysée ou KO, son tour passe.
4. Choix : le joueur ou l'IA produit une Commande.
5. Le coût est payé. Si l'unité a Acouphène, la cible peut être tirée au hasard.
6. Les effets s'appliquent dans l'ordre, cible par cible.
7. Fin de tour : statuts « fin de tour », durées −1, expirations.
8. Les compteurs des secrets sont mis à jour.
9. Vérification de la victoire et de la défaite.

## 3. Statistiques

| ID | Définition | Type | Plage | Croît avec les mondes |
|---|---|---|---|---|
| stat.pv_max | Points de vie maximum. | entier | 1–9999 | oui |
| stat.pt_max | Points de tech maximum. Les techs les dépensent. | entier | 0–999 | oui |
| stat.attaque | Force des attaques normales et des techs de contact. | entier | 1–255 | oui |
| stat.magie | Force des techs élémentaires et des soins. | entier | 1–255 | oui |
| stat.defense | Réduit tous les dégâts reçus. | entier | 0–255 | oui |
| stat.vitesse | Vitesse de remplissage de la jauge ATB. | entier | 1–16 | non |

Stats secondaires (cibles des passifs, base 0) :

| ID | Définition |
|---|---|
| stat.soins_recus | Bonus en % sur les soins reçus. |
| stat.degats_contact | Bonus en % sur les attaques de contact. |
| stat.degats_type_choisi | Bonus en % sur les attaques du type choisi (Rosie). |
| stat.duree_accelere_donne | Tours en plus sur le statut Accéléré donné. |

Il n'y a pas de précision ni d'esquive : une attaque touche toujours, sauf si un statut dit le contraire.

## 4. Formules

- **Dégâts** : `arrondi(puissance × stat × 50 / (50 + défense) × aléa(0,9–1,1) × élément × critique)`, minimum 1.
- **Critique** : 5 % de chance, ×1,5.
- **Élément** : « bat » ×1,5 ; même type ×0,5 ; sinon ×1,0. Le type de la cible est son type actuel (mode de Violette ; pour Rosie, Multimodal, le type de la dernière attaque reçue). L'attaque normale est neutre.
- **Faiblesse touchée** : +25 de jauge pour l'attaquant.
- **Zone** (ligne, cercle, cône, tous) : ×0,7 par cible.
- **Soin** : `puissance × magie`, sans défense.
- **Jauge ATB** : `jauge += vitesse × 5 × dt (s)`, pleine à 100. Départ : `vitesse × 3 + aléatoire(0–20)`.
- **Croissance** : équipe `base × (1 + 0,25 × mondes_finis)` ; ennemis `base × (1 + 0,2 × mondes_finis)`. La vitesse ne croît pas.
- **Modificateurs**, ordre unique : `base → + plats → × (1 + Σ %) → × multiplicateurs → bornes → arrondi`.

### 4.1 Table des types
| Élément | Couleur | Icône | Bat |
|---|---|---|---|
| Foudre | rouge | eclair | Travaux, Gaz |
| Eau | bleu | goutte | Foudre, Chimie |
| Fibre | vert | cable_brin_de_fibre | — |
| Thermique (froid) | violet + damier bleu | flocon | Travaux |
| Thermique (chaud) | violet + damier orange | thermometre | Travaux |
| Chimie | orange | distillateur | Travaux |
| Gaz | jaune | flamme | Travaux, Thermique |
| Multimodal | rose | etoile | — |
| Travaux | blanc | lame_scie_circulaire | Boue, Eau, Fibre |
| Boue | marron | flaque | Eau, Foudre |
| Neutre | gris | rond | — |

Chaque élément a une couleur **et** une forme d'icône, pour les joueurs daltoniens.

## 5. Combat

### 5.1 Techs
| Rang | Puissance | Coût PT | Obtenue |
|---|---|---|---|
| 1 | 1,5 | 3 | debut prologue |
| 2 | 1,5 | 3 | fin prologue |
| 3 | 1,8 | 5 | mondes finis 1 |
| 4 | 1,8 | 5 | mondes finis 2 |
| 5 | 2,2 | 7 | mondes finis 3 |
| 6 | 2,2 | 7 | mondes finis 4 |
| 7 | 2,6 | 10 | mondes finis 5 |
| 8 | 3,0 | 12 | mondes finis 7 |

8 techs simples par perso (72). Le compteur de techs est commun à l'équipe : une recrue arrive avec le même nombre de techs que Red. Les triples se débloquent à 6 mondes finis. La tech 8 récompense le 7ᵉ monde, qui est optionnel.

> À COMPLÉTER — Les 72 techs simples, 36 doubles et 28 triples se conçoivent ensemble. Pour chaque double et triple : quelle fonction stratégique justifie de choisir ce duo ou ce trio ?

### 5.2 Statuts
Un tour = un tour de la cible (sa jauge pleine).

| Statut | Effet | Durée | Cumul |
|---|---|---|---|
| Poison | −6 % PV max par tour | 3 | rafraichir |
| Brûlure | −4 % PV max par tour | 3 | cumuler (max 3) |
| Embourbé | −3 % PV max par tour par cumul ; Vitesse −10 % par cumul | 4 | cumuler (max 5) |
| Gelé | Vitesse ×0,5 | 2 | rafraichir |
| Paralysé | ne joue pas | 1 | ignorer, immunité 2 tours après |
| Acouphène | 35 % de chance de viser une cible au hasard, alliés compris | 3 | rafraichir |
| Muet | interdit : double, triple, speciale_ennemi | 3 | rafraichir |
| Fragile | Défense ×0,5 | 3 | rafraichir |
| Protégé | Défense ×1,5 | 3 | rafraichir |
| Accéléré | Vitesse ×1,5 | 3 | rafraichir |
| Ignoré | son type ne change pas | 3 | rafraichir |
| KO | hors combat | jusqu'au réveil | ignorer |

Muet sur un ennemi : bloque ses attaques spéciales (celles qu'il prépare).

### 5.3 Rythme
Pas de cible chiffrée. Le simulateur (joueur intelligent) donne victoires, tours par héros, durée et PV perdus ; Raphael juge si c'est correct. Principe : jouer au hasard doit faire perdre.

## 6. Personnages

Red est la référence : tous ses multiplicateurs valent 1,0.

| Perso | Élément | N° | Rôle | En un mot | PV | PT | Att | Mag | Déf | Vit |
|---|---|---|---|---|---|---|---|---|---|---|
| Red | Foudre | 1 | DPS burst / choc | réglementaire | 120 | 30 | 12 | 12 | 10 | 10 |
| Violette | Thermique (froid) | 4 | Élémentaliste thermique | chaud ou froid | 96 | 36 | 8 | 17 | 8 | 10 |
| Barbe-Bleue | Eau | 2 | Soigneur / purificateur | soigne tout le monde | 132 | 39 | 7 | 16 | 10 | 9 |
| Blanchard | Travaux | 8 | Architecte de terrain / cutter | un mur | 156 | 24 | 13 | 7 | 16 | 6 |
| « Le Roux » | Chimie | 5 | Débuffeur / alchimiste | en combinaison | 120 | 33 | 8 | 13 | 12 | 8 |
| Rosie | Multimodal | 7 | Stratège / maître du chaos | jamais pareil | 120 | 39 | 12 | 12 | 10 | 12 |
| Olivier | Fibre | 3 | Support / vitesse | va trop vite | 84 | 30 | 10 | 12 | 7 | 15 |
| Jaunathan | Gaz | 6 | DPS explosif / risque-tout | tout pète | 108 | 27 | 19 | 16 | 5 | 11 |
| Brunehilde | Boue | 9 | DPS sur la durée / corrompeur | lente mais ça monte | 144 | 30 | 11 | 13 | 10 | 8 |

Stats au monde 0. Violette (Thermique) a deux modes, Froid et Chaud. Dans les deux modes, elle bat Travaux et elle est faible au Gaz. Le mode change la couleur, l'icône et le type de ses techs. Les techs explosives de Jaunathan lui coûtent 10 % de ses PV.

### 6.1 Personnalités (ennéagramme)
Le « mensonge sur soi » donne le défaut du perso. La fin de son monde lui montre que ce mensonge est faux. Le héros et le Maire sont tous les deux des 1 : le Maire est le héros qui a mal tourné.

| Perso | N° | Mensonge sur soi | Défaut | Motivation | Intégration vers | Doit accepter |
|---|---|---|---|---|---|---|
| Red | 1 | « Si je fais tout dans les règles, j'aurai enfin ma place ici. » | Rigidité. Colère rentrée. Il corrige tout le monde. | Il suit les consignes du contact à la lettre. Pour sauver la Terre, il doit désobéir (les 8 secrets). | Rosie | Sortir des règles avec joie. |
| Barbe-Bleue | 2 | « On m'aime seulement quand on a besoin de moi. » | Il aide sans que l'on demande. Il ne demande jamais d'aide. | Il rejoint l'équipe parce que le héros « a besoin de lui ». Il apprend à recevoir. | Violette | Avoir des besoins et recevoir de l'aide. |
| Olivier | 3 | « Je vaux mon nombre de raccordements. » | Vanité. Il bâcle pour aller vite. Il ment sur ses résultats. | Le vaisseau est le plus gros chantier de son CV. Il apprend à finir un travail que personne ne voit. | Jaunathan | Défaire son propre travail pour le bien des autres. |
| Violette | 4 | « Il me manque une chose que tous les autres ont. » | Envie. Humeur chaude ou froide. elle se dit incompris. | elle est jaloux du héros, qui est plus différent que lui. Ensuite, elle s'attache à lui. | Red | Faire le travail avec méthode, sans saute d'humeur. |
| « Le Roux » | 5 | « Le monde me vide. Je dois tout comprendre seul avant d'agir. » | Il garde son temps et son savoir pour lui. Il reste dans sa combinaison. | Il veut étudier le vaisseau et le héros comme des échantillons. Il apprend à partager. | Blanchard | Agir avant de tout savoir. Aller au contact. |
| Jaunathan | 6 | « Je ne peux me fier ni au monde, ni à moi. » | La peur le rend téméraire. Il soupçonne tout le monde. Il teste la loyauté. | Il cherche un chef fiable. Il est le premier à douter du contact des SMS. | Brunehilde | Rester calme. Faire confiance. |
| Rosie | 7 | « Si je m'arrête, la douleur me rattrape. » | Fuite en avant. elle commence tout et ne finit rien. | Le vaisseau est la sortie parfaite. Il apprend à rester. | « Le Roux » | Rester le même. Tenir une seule chose. |
| Blanchard | 8 | « Si je montre une faiblesse, on m'écrase. » | Domination. Excès. Il construit des murs partout. | Il protège son quartier contre le Maire. Il accepte de laisser tomber un mur. | Barbe-Bleue | Tomber, et laisser un autre le relever. |
| Brunehilde | 9 | « Ma présence ne change rien, alors je ne dérange pas. » | Inertie. Il dit oui à tout. Rancune silencieuse. | elle suit le groupe par confort. elle dit le premier « non » de sa vie. | Olivier | Ne plus suivre le courant. Vouloir une chose. |

Le Maire (1) : « Je suis le seul à tenir cette ville debout, donc mes fautes ne comptent pas. » Défaut : Hypocrisie. Il contrôle tout par des arrêtés. Motivation : Il interdit le décollage pour cacher ses détournements de fonds.

### 6.2 Secrets et état « sain »
Chaque perso a deux états : **normal** et **sain**. Le secret de son chapitre est une manière déguisée de résoudre sa tension. Quand un compteur va dans le bon sens, la recrue dit une réplique de progrès. Spam envoie des SMS ironiques qui suggèrent le secret. L'échec n'est jamais annoncé. Un secret réussi rend le perso sain : ses dialogues passent à la version positive et son passif s'active. Red devient sain en dernier, au début de la finale, si les 8 autres le sont.

| Perso | Secret | Vérifié | Passif sain |
|---|---|---|---|
| Red | Les 8 autres persos sont sains. Red désobéit à la dernière consigne de Spam. | debut finale | **Désobéissance** : Ses techs ignorent les arrêtés municipaux du Maire. |
| Violette | Violette utilise autant d'attaques calorifiques que frigorifiques. | fin boss | **Sang-froid** : Changer de mode rend +50 de jauge ATB. |
| Barbe-Bleue | Barbe-Bleue ne soigne personne. Un équipier le soigne. | fin boss | **Savoir recevoir** : Les soins qu'il reçoit valent +25 %. |
| Blanchard | Blanchard est mis KO, puis un équipier le relève. | fin boss | **Se relever** : Une fois par combat, il se relève d'un KO avec 1 PV. |
| « Le Roux » | Aucune analyse. Le Roux donne le dernier coup au boss, au contact. | fin boss | **Au contact** : Ses attaques de contact font +30 % de dégâts. |
| Rosie | Rosie garde un seul type jusqu'à la fin du boss. | fin boss | **Tenir une chose** : Elle choisit son type au début du combat, sur une roue autour d'elle, et le garde. Ses attaques de ce type font +20 %. |
| Olivier | Le joueur débranche tous les câbles cachés de la carte. | fin boss | **Travail fini** : Le statut Accéléré qu'il donne dure 2 tours de plus. |
| Jaunathan | L'équipe n'agit pas pendant les 3 tours de charge du boss. | fin boss | **Calme** : Immunisé contre Acouphène et contre ses propres dégâts d'explosion. |
| Brunehilde | Le joueur prend toujours le chemin boueux qui remonte le courant. | fin boss | **Dire non** : Le premier statut négatif reçu dans chaque combat est refusé. |

## 7. Ennemis et IA

| Archétype | En un mot | PV | Att | Mag | Déf | Vit | Billets | Silhouette |
|---|---|---|---|---|---|---|---|---|
| commun | normal | 34 | 14 | 10 | 8 | 8 | 5 | moyenne |
| rapide | rapide mais fragile | 22 | 12 | 9 | 4 | 14 | 4 | petite |
| lourd | lent et blindé | 60 | 18 | 8 | 25 | 5 | 8 | large |
| boss | 2 phases, 1 faiblesse claire | 440 | 17 | 14 | 15 | 9 | 40 | tres_grande |

Stats au monde 0. Boss : PV × (héros ÷ 3), phase 2 à 50 % des PV, une faiblesse claire. Grosses attaques annoncées un tour avant. L'IA est une liste de comportements pondérés avec conditions, dans les données. Au chapitre 1, les groupes ont 2 ennemis ; dans le prologue, 2 au maximum.

### 7.1 Boss
| Chapitre | Boss | Description | Intérêt du Maire |
|---|---|---|---|
| Poste source | La batterie de démarrage | La pièce du vaisseau elle-même : la batterie qui sert de transformateur. | — |
| Centrale chaud / froid | Le régulateur | Le régulateur. Il est intelligent, donc fou. Il alterne des phases de froid et des phases de chaud dans la salle. | Il augmente les prix du chauffage et de la climatisation. |
| Fontaine / Château d'eau | L'homme-poisson | Un homme-poisson. Il profite de l'inondation pour faire des vols. | Il est ami avec les assurances. |
| Tranchée ouverte | La troupe de maçons | Une troupe de maçons. La mairie les paie depuis 100 ans pour un chantier impossible. | Il prend sa part sur le marché public. |
| Bassin chimique | Le patron de l'usine | Le patron de l'usine. Il vend la fuite radioactive. | Il a des parts dans l'usine. « Les habitants sont contents et fiers de cette usine ! » |
| Bureaux d'étude | L'agent IA des bureaux | L'agent IA qui aide les employés. C'est un ordinateur. Il contrôle le réseau et les imprimantes. | Le désordre des plans cache ses comptes. |
| Datacenter | L'antenne | L'antenne. Elle est accro aux jeux et aux sites douteux. Il faut la faire bouger et arrêter son addiction. | C'est lui qui regarde tout cela sans arrêt. |
| Poste de détente gaz | Le terroriste | Un terroriste. « Le propulseur m'a parlé. » | Il s'en moque. Il ne veut pas de vagues. |
| Les égouts / Grand Collecteur | L'armée de rats | Une armée de rats très contents du bouchon. | Il élève des rats de compagnie. |

Le boss du prologue est la batterie de démarrage elle-même. Red est seul : ce boss a ses propres stats (PV 110, Att 11, Déf 8, à régler). Avec la règle générale (PV × héros ÷ 3), Red gagnait 0 % des combats ; avec ces stats, 100 %, en perdant environ 60 % de ses PV.

Le Maire a 3 phases : le Maire et ses sbires, le mécha-Maire, l'IA derrière le Maire. Chaque « arrêté municipal » change une règle du combat (par exemple : un type interdit pendant 3 tours).

> À COMPLÉTER — Nom, élément, faiblesse, IA et attaques de chaque ennemi et de chaque boss. Quels arrêtés municipaux pour le Maire ?

## 8. Progression

Pas d'XP. Chaque monde fini donne le bonus de croissance et une tech à toute l'équipe. Les ennemis s'adaptent au nombre de mondes finis. Pas de grind : les ennemis ne reviennent pas.

| Fin | Conditions | Résumé |
|---|---|---|
| Fin 1 | pieces entre [6, 7] | Le vaisseau décolle. La Terre est détruite. |
| Fin 2 | pieces egal 8; persos_sains inf 8 | La Terre est détruite, mais les 8 équipiers partent avec Red. |
| Fin 3 | pieces egal 8; persos_sains egal 8 | La Terre est sauvée. |

## 9. Économie

Les combats rapportent seulement des billets (aussi les coffres et les boss). Il n'y a ni équipement ni amélioration. Le distributeur de chaque chapitre vend des potions ; son stock est dans les données du chapitre.

| Objet | Effet | Prix |
|---|---|---|
| Petit soin | +30 % PV max | 10 |
| Grand soin | +60 % PV max | 25 |
| Soin total | +100 % PV max | 60 |
| Petite magie | +30 % PT max | 15 |
| Grande magie | +60 % PT max | 35 |
| Magie totale | +100 % PT max | 80 |
| Réveil | retire KO ; +25 % PV max | 30 |
| Réveil total | retire KO ; +100 % PV max | 90 |
| Potion d'ignorance | applique Ignoré (100 %) | non vendu |

Inventaire : 9 par objet. Environ 150 billets par monde.

> À COMPLÉTER — Les prix sont trop bas : le jeu doit être difficile. Quel prix pour chaque potion, et quel stock dans chaque distributeur ?

## 10. Mondes et rencontres

Chaque monde : 5 à 6 combats fixes, ennemis visibles sur la carte, 2 points de sauvegarde (soin complet), un distributeur, un secret. Les PV et les PT ne remontent pas entre les combats, sauf aux points de sauvegarde et avec des potions. Défaite : le combat recommence tout de suite, sans perte. Après 3 défaites, Spam envoie la faiblesse par SMS. Après 5, le jeu propose une fois le « mode stagiaire » (dégâts reçus ×0,75).

Prologue : combat 1 = attaque (1 ennemi), combat 2 = tech (1 ennemi), combat 3 = potion (2 ennemis), puis un point de soin.

> À COMPLÉTER — La carte de chaque monde (3 à 5 salles), l'emplacement des combats, des coffres, des câbles (Datacenter) et des embranchements (égouts).

## 11. Équilibrage

Simulation de 1 000 combats par ligne (prototype Python `outils/simuler_combat_prototype.py`). Les ennemis ont les valeurs de `data/`. L'équipe = Red + des recrues génériques (PV 110, PT 34, Att 11, Mag 13, Déf 9, Vit 9), pas encore les 9 profils. Simulation dure : pas de soins, pas d'éléments, pas de potions, une seule tech.

| Cas | Victoire | Tours par héros | Durée | PV perdus |
|---|---|---|---|---|
| Prologue, Red seul, 1 commun | 100,0 % | 3,0 | 11 s | 20 % |
| Prologue, Red seul, commun + rapide | 100,0 % | 5,0 | 22 s | 53 % |
| Chapitre 1, 2 héros, commun + rapide | 100,0 % | 2,7 | 16 s | 17 % |
| Chapitre 3, 3 héros, groupe complet | 100,0 % | 4,0 | 27 s | 14 % |
| Chapitre 8, 3 héros, groupe complet | 100,0 % | 4,4 | 30 s | 11 % |
| Boss chapitre 1, 2 héros (PV x 2/3) | 98,8 % | 12,6 | 72 s | 76 % |
| Boss chapitre 3, 3 héros | 100,0 % | 12,7 | 87 s | 45 % |
| Boss chapitre 8, 3 héros | 100,0 % | 14,4 | 99 s | 41 % |

**Lecture.**

- **Combats normaux** : dans les cibles au début (14 à 17 % de PV perdus), un peu faciles à la fin (11 % au chapitre 8, pour une cible de 15 à 25 %). Les vraies techs de rang élevé vont réduire la durée ; il faudra sans doute monter l'attaque des ennemis ou leur croissance (0,20).
- **Boss** : trop faciles. L'équipe perd 41 à 45 % de ses PV (cible : 50 à 70 %). Test avec une attaque de boss à 20 au lieu de 17 : chapitre 3 = 53 %, chapitre 8 = 48 %, chapitre 1 à 2 héros = 74 % de victoires sans soin ni potion.
- **Contradiction dans les cibles** : 10 à 14 tours par héros donnent environ 70 à 100 s, pas 120 à 180 s. Il faut changer l'une des deux cibles.

> DÉCIDÉ — Pas de valeur globale : chaque boss et chaque ennemi est écrit et réglé un par un dans son JSON.

Variables à régler en premier : attaque des boss, PV des archétypes, croissance des ennemis, prix des potions. Le vrai réglage se fait à J6 avec le simulateur Godot.

## 12. Ressenti et retours

**Cœur du plaisir.** « Ça se serre, puis ça se relâche » (Sakurai). Tension : PV et PT qui ne remontent pas, potions chères, grosses attaques annoncées. Relâchement : point de sauvegarde, faiblesse trouvée, pièce et nouvelle tech, puis une réplique absurde.

| Événement | Canaux | Durée | Priorité | Passable | Détail |
|---|---|---|---|---|---|
| menu_curseur | son, visuel | 16 ms | 1 | non | son = tic |
| action_refusee | visuel, son, texte | 150 ms | 3 | non | visuel = menu_tremble; texte = texte.ui.pas_assez_pt |
| apercu_action | visuel | 0 ms | 2 | non | montre = ['zone_au_sol', 'cout_pt', 'faiblesse_connue'] |
| attaque_debut | visuel | 150 ms | 3 | non | visuel = saut_anticipation |
| degats_infliges | arret_image, visuel, son, chiffre | 600 ms | 5 | non | visuel = flash_1_image; chiffre_ms = 600 |
| critique | arret_image, camera, chiffre, son | 600 ms | 7 | non | chiffre_taille = 1.5; camera = secousse_legere |
| faiblesse_touchee | texte, son | 500 ms | 7 | non | texte = texte.ui.faible; couleur = element |
| resistance | chiffre, texte, son | 400 ms | 4 | non | chiffre_couleur = gris; texte = texte.ui.resiste |
| barre_pv_change | visuel | 400 ms | 2 | non | visuel = perte_immediate_puis_trainee |
| statut_applique | visuel, son | 300 ms | 4 | non | visuel = icone_et_teinte |
| ennemi_ko | arret_image, visuel | 400 ms | 5 | non | arret_ms = 120; visuel = clignote_billets_sautent |
| ko_allie | arret_image, visuel, son | 500 ms | 10 | non | arret_ms = 150; visuel = flash |
| attaque_preparee | texte, visuel, son | 800 ms | 8 | non | quand = un_tour_avant; visuel = aura |
| boss_vaincu | arret_image, visuel, son | 1500 ms | 9 | non | arret_ms = 400; visuel = explosion_eclair_feu_fumee |
| combat_victoire | chiffre, son | 1000 ms | 3 | oui | sans_fanfare = True |
| piece_et_tech | scene | 4000 ms | 9 | oui | note = Une seule scène : boss vaincu -> pièce -> nouvelle tech. |
| defaite | visuel, son | 1000 ms | 10 | non | choix_defaut = reessayer; reprise_max_ms = 2000 |
| sms_recu | son, vibration, visuel | 600 ms | 4 | oui |  |
| replique_perso | texte | 1500 ms | 3 | oui | note = Répliques de combat (normal / progrès / sain). |
| billets_gagnes | chiffre, son | 500 ms | 2 | non | comparaison_reelle = True |

- **Arrêt sur image** : `60 + 140 × (dégâts ÷ PV max de la cible)` ms, entre 60 et 200 ; critique +50 ms. La cible tremble fort, l'attaquant un peu.
- **Durées maximales** : entrée 16 ms ; transition 300 ms ; fin de combat 500 ms ; tech 2000 ms la première fois, puis 1000 ms.
- **Confort** : vitesse ×1 ou ×2, curseur mémorisé, fuite par maintien de 1000 ms (pas contre un boss), textes passables ligne par ligne, pause partout.
- **Hiérarchie des sons** : ko_allie > defaite > boss_vaincu > tech_apprise > critique > faiblesse_touchee > coup_boss > degats_infliges > statut_applique > billets_gagnes > menu > ambiance.
- **Premières minutes** : premier SMS avant 30 s, premier combat avant 90 s, tutoriel dans les 3 combats du prologue.
- **Lisibilité** : faiblesse affichée après son premier coup, bestiaire automatique, une silhouette par archétype, barre de PV ennemie sans chiffres.
- **Récompenses** : 1 s pour un combat normal, 3 s pour un boss, 4 s pour la scène boss → pièce → tech. Le total de billets est comparé à un objet réel absurde.

## 13. Architecture technique

Voir `workspace.dsl` pour les diagrammes. Résumé :

- **Couches** : `presentation → regles → donnees`. Le moteur de règles est du GDScript pur (classes `RefCounted`) : il ne connaît ni Node, ni scène, ni son. Il reçoit des Commandes et émet des événements.
- **Données** : tout le contenu est dans `data/` (JSON + JSON Schema). Ajouter un ennemi, une tech, un objet, un secret ou une réplique = ajouter une entrée JSON.
- **Effets** : une tech, un objet, un statut ou un passif est une liste de primitives (liste fermée). Une nouvelle primitive est le seul changement de code autorisé pour du contenu.
- **Sauvegarde** : seulement des IDs et des valeurs, avec un numéro de version.
- **Outils** : validateur Python (schémas + références croisées), simulateur et tests en Godot headless (GUT), pipelines sprite et musique.

Patterns retenus :

| Pattern | Où | Pourquoi |
|---|---|---|
| Type Object | Registre, persos, archétypes, ennemis | Un ennemi est une donnée, pas une classe : ~30 ennemis sans code. |
| Composition d'effets | Résolveur d'effets | 136 techs, 9 objets, 12 statuts, 9 passifs avec une liste fermée de primitives. |
| Command | Résolveur de combat | Joueur et IA produisent la même Commande : aperçu, combat auto, rejeu, tests. |
| State | Résolveur de combat, jeu | ATB : attente → choix → résolution → fin de tour → victoire / défaite ; jeu : carte, combat, menu, dialogue. |
| Event Queue + Observer | Bus d'événements → retours, dialogues, secrets | La présentation et les secrets écoutent sans que le moteur les connaisse ; priorités des retours. |
| Strategy | IA ennemie | Comportements pondérés lus dans les données. |
| Aléatoire injecté à graine | Aléatoire | Combats reproductibles pour les tests et la simulation. |

Patterns écartés : héritage par type de contenu (`class Slime extends Ennemi`), singletons partout (les autoloads Godot restent dans la présentation), ECS (tour par tour avec peu d'unités), langage de script ou expressions dans les données (pas de modding prévu), Dirty Flag (les stats se recalculent à la demande, une fois par action).

### 13.1 Ordre de construction
1. Chargeur + validateur de données + schémas.
2. Moteur de règles pur + simulateur headless : un combat complet sans graphisme.
3. Un combat jouable à l'écran : 1 perso, 2 ennemis, 3 techs, avec les retours de `feedback.json`.
4. Progression (mondes finis, techs, secrets, état sain) + sauvegarde.
5. Carte, hub (carrefour et recrutement) et mondes.
6. Contenu : uniquement des fichiers JSON.
7. Ressenti et équilibrage avec le rapport du simulateur.

## 14. Direction artistique

Pixel art 16 bits, à l'échelle de Chrono Trigger (SNES : écran 256×224, tuiles 16×16, Crono ≈ 15×36 px au repos).

- **Écran** : 384×216 px (même hauteur de vue que Chrono Trigger, en 16:9). Agrandi par un nombre entier : ×3 en fenêtre (1152×648), ×5 en 1920×1080. Pixels nets.

Dimensions des images, en pixels, à la taille du jeu (pas agrandies) :

| Image | Dimensions |
|---|---|
| Tuile | 16×16 |
| Perso, PNJ | ≈ 16×32 dessiné, dans une case de planche 32×48 (marge pour les poses d'action) |
| Ennemi | 16 à 32 ; boss 64 et plus |
| Décor, objet de carte | multiples de 16 (16×16, 16×32, 32×32…) ; coffre 16×16 |
| Portrait de dialogue | 96 de haut, largeur libre (≈ 64–80), regard vers la droite ; Spam (téléphone) : 96 de haut |
| Cadre de fenêtre | 32×32, bord de 4 (étiré en 9 morceaux) |
| Jauge ATB | 48×8 (à valider) |
| Icône d'élément | 8×8, à la taille du texte (à valider) |
| Icône de pièce | 16×16 (à valider) |
| Image de fin | 384×216 (plein écran) |
| Police | Pixel Operator 8, 8 px |

Un fichier plus grand est réduit sans lissage par les pipelines (`--taille`, `--hauteur`) ; mieux vaut dessiner à la bonne taille.
- **Palette** : couleurs de base pures. Rouge = (1, 0, 0), bleu = (0, 0, 1), vert = (0, 1, 0), jaune = (1, 1, 0), orange = (1 ; 0,5 ; 0), violet = (0,5 ; 0 ; 1), rose = (1 ; 0,5 ; 0,75), blanc = (1, 1, 1), marron = (0,5 ; 0,25 ; 0), gris = (0,5 ; 0,5 ; 0,5). Dans `data/elements.json`, `couleur_rgb`.
- **Style** : classique, époque Chrono Trigger. 

## 15. Musique et son

cf. /analyse-musique-chrono-trigger.md

## 16. Narration, personnages, dialogues

Déjà décidé : dialogues courts et absurdes (ton *Kaamelott*). La peau verte de Red montre seulement au joueur qu'il est un alien. Les PNJ font des hypothèses ; ils ne sont jamais racistes ni désobligeants.

| Lieu | Théorie d'un PNJ sur la peau verte |
|---|---|
| Poste source | « Il a touché un fil de terre. Le vert et jaune, ça déteint. » |
| Centrale chaud / froid | « C'est une engelure. Ou un coup de chaud. Dans ce quartier, on ne sait jamais. » |
| Fontaine / Château d'eau | « Il boit l'eau de la fontaine. Regardez les statues : elles sont vertes aussi. » |
| Tranchée ouverte | « Il a dormi sur un tracé de chantier. La peinture de marquage, ça ne part pas. » |
| Bassin chimique | « Il utilise notre détachant. Aucun lien avec l'usine. » |
| Bureaux d'étude | « Erreur d'impression. Il est sorti sans cartouche magenta. » |
| Datacenter | « C'est un filtre. Ma nièce a le même sur ses photos. » |
| Poste de détente gaz | « C'est la nausée. Avec l'odeur du gaz, tout le monde est un peu vert ici. » |
| Les égouts / Grand Collecteur | « Il est très propre, en fait. C'est nous qui sommes marron. » |

Théories de réserve : maladie de peau, pays lointain, jour de carnaval, gothique, prank, trop de sardines à midi.

> À COMPLÉTER

- Quelles répliques normal / progrès / sain pour chaque perso ?
- Quels SMS de Spam pour chaque chapitre (histoire, objectif, indices) ?
- Quand le jeu révèle-t-il que le décollage détruit la Terre ?

## 17. Interface
Toutes les chaînes viennent de `data/textes/fr.json` (`texte.ui.*`). Tailles des images : §14.

- **Police** : Pixel Operator 8, 8 px, sans lissage. **Cadre** : original, inspiré de Chrono Trigger, 80 % d'opacité (`src/presentation/interface/`).
- **Dialogues** : boîte en bas de l'écran, passable ligne par ligne. Portrait par émotion : le premier qui parle à gauche, le suivant à droite ; celui qui se tait reste, assombri.
- **SMS de Spam** : pas de téléphone à l'écran ni de menu SMS. Un SMS est une réplique dans la boîte de dialogue (locuteur `pnj.spam`) ; son portrait est un téléphone.
- **Écran titre** : nom du jeu, puis Nouvelle partie, Continuer (si une sauvegarde existe), Options, Quitter.
- **Menu pause** (Menu, partout) : Reprendre, Équipe, Objets (soins et réveils hors combat), Bestiaire, Options, Sauvegarder (au hub seulement, hors combat), Écran titre (avec confirmation). Les billets sont affichés en titre.
- **Options** (`user://options.cfg`, hors sauvegarde) : volume musique, volume sons, vitesse des combats (×1 / ×2), jauges Actif / Attente, plein écran, touches.
- **Touches** : haut, bas, gauche, droite, valider, annuler, menu, vitesse ×2. Clavier (flèches ou ZQSD/WASD) et manette ; seul le clavier se change dans Options → Touches.
- **Combat** : par héros, une ligne nom, PV, PT et jauge ATB. Menu Attaque / Tech / Objet / Mode (si le perso en a) / Attendre ; le curseur se souvient du dernier choix. Ennemis : barre de PV sans chiffres, aperçu de la cible et de la zone. Refus affichés en texte (« Pas assez de PT », « Interdit en ce moment »). Roue des types autour de Rosie saine au début du combat.
- **Hub** : parler à un partenaire, l'emmener ou le laisser ; carrefour « Où aller ? » ; distributeur (achat de potions).
- **Notifications** : courtes, en surimpression (sauvegarde faite, billets ou objets reçus, recrue, achat refusé, vitesse ×2).

> À COMPLÉTER

- Image de l'écran titre.
- Interface finale : jauges et icônes des éléments (dessins).

## 18. Plateformes et planning

> À COMPLÉTER

- Steam : quand préparer la page « Coming Soon » ?
- Quelle configuration minimale ?
- Quelles captures pour la page Steam ?
