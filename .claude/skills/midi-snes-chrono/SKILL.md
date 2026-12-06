---
name: midi-snes-chrono
description: Transforme les stems MIDI de Suno (un .mid par stem - Bass, Drums, Vocals, Keyboard...) en un seul .mid multipiste façon Super Nintendo - 8 voix d'une note chacune, instruments proches de Chrono Trigger, mode imposé (dorien, lydien...), boucle exacte en mesures et en secondes pour Godot. Utiliser dès que l'utilisateur dépose des stems MIDI Suno et veut une musique « SNES », « 8 pistes », « Chrono Trigger » ou une boucle de jeu à 8 voix. Pour un nettoyage générique sans contrainte SNES, voir midi-boucle-jeu.
---

# Stems MIDI Suno → boucle SNES à 8 voix

Outil : `scripts/nettoyer_midi.py` (dépendance : `pip install mido`). Réglages : `scripts/nettoyer_midi.json`. Chemins relatifs au dossier de ce skill.
Claude n'écoute pas l'audio : il travaille sur les notes. L'oreille de l'utilisateur fait le dernier contrôle.

## 1. Recevoir
- Les stems arrivent dans un dossier, ex. `dump/<morceau>/`, nommés `... (Bass).mid`, `... (Vocals).mid`, etc.
- Demander seulement si absent : le **mode** (l'utilisateur le donne, ex. dorien). La tonique est détectée.

## 2. Inspecter avant de lancer
Chaque stem Suno contient plusieurs sous-pistes (une par section ou par instrument transcrit), avec des programmes GM qui changent d'un morceau à l'autre. Pour chaque stem, lister : sous-piste, canal, programme GM, nombre de notes, mesures couvertes, registre, polyphonie, vélocités.
Puis vérifier que chaque voix du JSON a une source réelle (`stem` + `programmes`). Sinon, corriger `sources` dans le JSON. Une voix vide = une source mal réglée.

## 3. Lancer
```
python scripts/nettoyer_midi.py dump/<morceau> --mode dorien
# options : --tonique Bb   --boucle DEBUT:LONGUEUR (mesures, 0 = première)   --config autre.json
```
Sortie dans `dump/<morceau>/propre/` : `<morceau>.mid` (piste 0 = tempo, mesure, armure, texte du mode, marqueurs « Boucle debut / fin » ; pistes 1–8 = les voix), `<morceau>.json` (points de boucle), `rapport.md` (corrections par voix).

## 4. Les 8 voix (comme la puce SPC700 : une voix = une note à la fois)
| # | Rôle | Instrument GM (Chrono Trigger) | Règle de réduction |
|---|---|---|---|
| 1 | Mélodie | Flûte 73 | note la plus aiguë par attaque |
| 2 | Contre-chant | Cordes 48 | la plus aiguë |
| 3 | Arpège | Harpe 46 | la plus aiguë |
| 4 | Accord haut | Piano 0 | 1re note de l'accord (rang 0) |
| 5 | Accord bas | Chœur 52 | 2e note de l'accord (rang 1) ; même registre que la voix 4 pour éviter les croisements |
| 6 | Basse | Fretless 35 | la plus grave |
| 7 | Batterie | canal 10 : caisse claire, grosse caisse, clap | priorité = ordre de la liste `notes` |
| 8 | Percussions | canal 10 : crash, charleston, tambourin, side-stick | priorité = ordre de la liste |

Palette par monde (voir `analyse-musique-chrono-trigger.md` §6–7) : changer `programme` et `instrument` dans le JSON, jamais le code. Ex. centrale (dorien) = cuivres 61 + boîte à musique 10 ; égouts = basse + marimba 12. Pas de sample tiré d'un jeu existant.

## 5. Les règles appliquées (dans cet ordre)
1. **Tempo** : un seul BPM = médiane arrondie de la carte de tempo Suno. Les ticks Suno suivent déjà les temps : on garde les ticks, on remplace la carte.
2. **Décalage global** : Suno joue en avance. On cherche le décalage (±40 ticks) qui minimise la distance de toutes les attaques à la grille double croche (120 ticks à 480/noire). Sur test_recording : +10.
3. **Notes fantômes** : retirées si durée < 60 ticks (triple croche) ou vélocité < 35 % du maximum de leur sous-piste. Batterie : vélocité < 25.
4. **Quantification** : double croche (120) par défaut ; triolet de croche (160) seulement si l'attaque est à ≤ 15 ticks du triolet et à ≥ 30 ticks de la double croche. Un triolet seul dans son temps est redressé. Durée minimale = un pas de grille.
5. **Octaves** : chaque note ramenée par octaves dans le registre de sa voix ; puis une note isolée à plus de 9 demi-tons de ses deux voisines est déplacée d'une octave si cela la rapproche des deux.
6. **Tonalité** : score par tonique = part de la durée totale dans la gamme du mode + 0,2 × part de la basse sur la tonique. Le rapport donne les 3 meilleures.
7. **Fausses notes** : une note hors gamme passe au voisin à un demi-ton qui est dans la gamme. Choix : d'abord celui qui est dans la triade construite sur la basse du moment ; sinon dans la direction de la note suivante ; sinon vers le bas. Gardée si chromatisme voulu : durée ≤ double croche, entre deux notes à un demi-ton, même direction.
8. **Accords** : nettoyés par les seuils de fantômes ; chaque attaque à ≤ 1 double croche d'une attaque de basse est recalée sur la basse.
9. **Une note à la fois** : chaque note est coupée à l'attaque suivante de sa voix.
10. **Boucle** : longueurs essayées 32, puis 16, puis 8 mesures. Pour chaque début `s`, score = similarité (cosinus des hauteurs pondérées par la durée, basse × 2) entre les mesures `s, s+1` et `s+L, s+L+1`, + 0,1 si `s` est un multiple de 4. On garde le meilleur. Les mesures avant `s` deviennent une intro jouée une fois.
11. **Point de boucle** : les notes sont coupées à `s` et à `s+L` ; rien ne sonne à travers.
12. **Raccord** : si la dernière note de basse de la boucle est la même que la première, elle descend au degré de la gamme juste en dessous (ex. Ab vers Bb), pour mener au début.
13. **Trop court** (< 50 s) : la boucle est doublée, la mélodie reprise à l'octave au second passage.

Tous les seuils sont dans le JSON (`grille`, `fantomes`, `alignement_basse`, `chromatisme_garde_duree_max`, `boucle`).

## 6. Vérifier
Relire le .mid produit : polyphonie max 1 par piste, aucune attaque hors grille, fin de toutes les pistes = fin de boucle, aucune piste vide. Regarder 2–3 mesures de mélodie et de basse pour juger le résultat.

## 7. Godot 4
Durée d'une mesure 4/4 = 240 / BPM s. Le JSON donne début et fin en mesures, temps, ticks, secondes et échantillons à 44,1 kHz.
- OGG : `loop = true`, `loop_offset` = secondes du début (durée de l'intro). Le fichier rendu doit s'arrêter exactement à la fin de boucle.
- WAV : `loop_mode = Forward`, `loop_begin` / `loop_end` en échantillons.
- Rendu audio : fait par l'utilisateur (DAW, chipsynth SFC…). Écho qui dépasse : replier la queue au début du fichier.

## 8. Rapport à l'utilisateur
Court : tempo, mode retenu (et candidats), décalage, boucle (mesures, secondes, pourquoi ce début, autres candidats), tableau des 8 voix (rôle, instrument, stem source), corrections principales, stems non utilisés. Puis les décisions à prendre : début de boucle (proposer l'alternative avec `--boucle`), instruments selon le monde, rendu audio.
Ne pas comparer à une cible esthétique : l'utilisateur juge à l'oreille.
