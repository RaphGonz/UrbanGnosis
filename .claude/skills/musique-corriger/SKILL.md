---
name: musique-corriger
description: Corrige les stems MIDI de Suno (un .mid par stem - Bass, Drums, Vocals, Keyboard...) et en fait un seul .mid multipiste façon Super Nintendo - 8 voix d'une note chacune, instruments proches de Chrono Trigger, quantification, notes fantômes, octaves, fausses notes selon le mode, accords alignés sur la basse, boucle exacte en mesures et en secondes pour Godot, puis retouches (arrangement A A B A, édition note à note). Utiliser dès que l'utilisateur donne des .mid issus de Suno ou d'une transcription audio, ou demande de corriger, allonger ou boucler une musique MIDI. La composition du prompt Suno se fait avant, avec musique-composer.
---

# Stems MIDI Suno → boucle SNES à 8 voix

Scripts (chemins relatifs au dossier de ce skill) :
- `scripts/nettoyer_midi.py` : toute la correction en une commande. Dépendance : `pip install mido`. Réglages : `scripts/nettoyer_midi.json`.
- `scripts/retoucher_midi.py` : inspection et retouches à la main (`info`, `to-json`, `from-json`, `split`, `arrange`). Sans dépendance.

Claude n'écoute pas l'audio : il travaille sur les notes. L'oreille de l'utilisateur fait le dernier contrôle.

## 1. Recevoir
- Les stems arrivent dans un dossier, ex. `dump/<morceau>/`, nommés `... (Bass).mid`, `... (Vocals).mid`, etc.
- Demander seulement si absent : le **mode** (l'utilisateur le donne, ex. dorien ; musique-composer l'a choisi). La tonique est détectée.

## 2. Inspecter avant de lancer
```
python scripts/retoucher_midi.py info "dump/<morceau>/<fichier> (Bass).mid"   # un appel par stem
```
Chaque stem Suno contient plusieurs sous-pistes (une par section ou par instrument transcrit), avec des programmes GM qui changent d'un morceau à l'autre. Pour chaque stem, relever : sous-piste, canal, programme GM, nombre de notes, registre, polyphonie, notes courtes et faibles.
Puis vérifier que chaque voix du JSON a une source réelle (`stem` + `programmes`). Sinon, corriger `sources` dans le JSON. Une voix vide = une source mal réglée.

| Signe | Problème probable |
| --- | --- |
| Basse avec polyphonie > 1 | notes fantômes ou harmoniques transcrites |
| Registre trop large (> 2 octaves pour une basse) | erreurs d'octave |
| Beaucoup de notes « courtes » / « faibles » | bruit de transcription |
| Nombre de mesures loin d'un entier | BPM faux ou départ décalé : vérifier avec l'utilisateur |

## 3. Lancer
```
python scripts/nettoyer_midi.py dump/<morceau> --mode dorien
# options : --tonique Bb   --boucle DEBUT:LONGUEUR (mesures, 0 = première)   --config autre.json
```
Sortie dans `dump/<morceau>/propre/` : `<morceau>.mid` (piste 0 = tempo, mesure, armure, texte du mode, marqueurs « Boucle debut / fin » ; pistes 1–8 = les voix), `<morceau>.json` (points de boucle), `rapport.md` (corrections par voix), `<morceau>_ecoute.mid` (intro + boucle deux fois, marqueur « Raccord » : pour entendre le raccord fin → début).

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
2. **Décalage global** : Suno joue en avance. On cherche le décalage (±40 ticks) qui minimise la distance de toutes les attaques à la grille double croche (120 ticks à 480/noire). Exemple constaté : +10.
3. **Notes fantômes** : retirées si durée < 60 ticks (triple croche) ou vélocité < 35 % du maximum de leur sous-piste. Batterie : vélocité < 25.
4. **Quantification** : double croche (120) par défaut ; triolet de croche (160) seulement si l'attaque est à ≤ 15 ticks du triolet et à ≥ 30 ticks de la double croche. Un triolet seul dans son temps est redressé. Durée minimale = un pas de grille.
5. **Octaves** : chaque note ramenée par octaves dans le registre de sa voix ; puis une note isolée à plus de 9 demi-tons de ses deux voisines est déplacée d'une octave si cela la rapproche des deux.
6. **Tonalité** : score par tonique = part de la durée totale dans la gamme du mode + 0,2 × part de la basse sur la tonique. Le rapport donne les 3 meilleures.
7. **Fausses notes** : une note hors gamme passe au voisin à un demi-ton qui est dans la gamme. Choix : d'abord celui qui est dans la triade construite sur la basse du moment ; sinon dans la direction de la note suivante ; sinon vers le bas. Gardée si chromatisme voulu : durée ≤ double croche, entre deux notes à un demi-ton, même direction.
8. **Accords** : nettoyés par les seuils de fantômes ; chaque attaque à ≤ 1 double croche d'une attaque de basse est recalée sur la basse.
9. **Une note à la fois** : chaque note est coupée à l'attaque suivante de sa voix.
10. **Boucle** : longueurs essayées 32, puis 16, puis 8 mesures. Pour un début `s` et une fin `e = s + L`, le raccord est bon si la mesure `e-1` ressemble à `s-1` (ce qui précède le début dans l'original) et si `e` ressemble à `s`. Ressemblance de deux mesures = 0,5 × cosinus des hauteurs (pondérées par la durée, basse × 2) + 0,3 × cosinus du rythme de batterie (16 cases) + 0,2 × présence comparable de la mélodie. Score = moyenne des deux, + 0,03 si `s` commence une phrase (multiple de `phrase_mesures` = 2). On garde le meilleur. Les mesures avant `s` sont retirées : le fichier commence au début de la boucle et boucle tel quel dans n'importe quel lecteur (`garder_intro: true` pour les garder comme intro jouée une fois ; le lecteur reprendrait alors à la mesure 0, souvent vide chez Suno).
    Ne pas se fier seulement à `e ≈ s` : sur test_recording, ce critère choisissait 4→36, où la mélodie revenait en milieu de phrase après 4 mesures sans mélodie. Le critère `e-1 ≈ s-1` donne 6→38, où la mesure 37 reprend presque exactement la mesure 5.
11. **Point de boucle** : les notes sont coupées à `s` et à `s+L` ; rien ne sonne à travers.
12. **Raccord** : si la dernière note de basse de la boucle est la même que la première, elle descend au degré de la gamme juste en dessous (ex. Ab avant Bb), pour mener au début.
13. **Trop court** (< 50 s) : la boucle est doublée, la mélodie reprise à l'octave au second passage.

Tous les seuils sont dans le JSON (`grille`, `fantomes`, `alignement_basse`, `chromatisme_garde_duree_max`, `boucle`).

## 6. Vérifier
Raccord : comparer les mesures `e-1`, `s-1` et `s` voix par voix (basse, mélodie, batterie). Faire écouter `<morceau>_ecoute.mid` autour du marqueur « Raccord ».
`python scripts/retoucher_midi.py info dump/<morceau>/propre/<morceau>.mid` : polyphonie max 1 par piste, aucune piste vide, nombre de mesures entier. Regarder 2–3 mesures de mélodie et de basse (via `to-json`) pour juger le résultat.

## 7. Retouches (si besoin, après le nettoyage)
Toujours dans un nouveau fichier numéroté (`01_`, `02_`…) ; ne jamais écraser l'original.
- **Arrangement par blocs** (plus fin que le doublement automatique) :
  ```
  python scripts/retoucher_midi.py arrange IN.mid OUT.mid --sections A=5-12,B=13-20 --order A,A,B,A
  ```
  Mesures numérotées à partir de 1 ici. Nombre de mesures pour une durée cible ≈ durée × BPM / 240 ; viser un multiple de 4 ou 8. `arrange` réécrit le fichier sans les marqueurs de boucle : relancer ensuite `nettoyer_midi.py` n'est pas possible sur ce fichier ; recalculer les points de boucle (240 / BPM s par mesure) et les écrire dans le rapport.
- **Édition note à note** (variation, mélodie à l'octave, nouvelle dernière mesure, note de basse qui monte vers la tonique) :
  ```
  python scripts/retoucher_midi.py to-json IN.mid edit.json   # notes = [[début_tick, durée_tick, hauteur, vélocité], …]
  # éditer edit.json avec un court script Python
  python scripts/retoucher_midi.py from-json edit.json OUT.mid
  ```
- **Jonction fin → début** : la dernière mesure mène au premier accord (souvent v, bVII ou IV vers i) ; la basse approche la première note par degré ou par quinte ; aucune note ne traverse le point de boucle.
- **Un fichier par instrument** : `python scripts/retoucher_midi.py split IN.mid dossier/`.

## 8. Godot 4
Durée d'une mesure 4/4 = 240 / BPM s. Le JSON donne début et fin en mesures, temps, ticks, secondes et échantillons à 44,1 kHz.
- OGG : `loop = true`, `loop_offset` = 0 (ou la durée de l'intro si `garder_intro`). Le fichier rendu doit s'arrêter exactement à la fin de boucle.
- WAV : `loop_mode = Forward`, `loop_begin` / `loop_end` en échantillons.
- Rendu audio : fait par l'utilisateur (DAW, chipsynth SFC…). Écho ou release qui dépasse : replier la queue au début du fichier, ou rendre deux passages et garder le second.

## 9. Rapport à l'utilisateur
Court : tempo, mode retenu (et candidats), décalage, boucle (mesures, secondes, pourquoi ce début, autres candidats), tableau des 8 voix (rôle, instrument, stem source), corrections principales, stems non utilisés, notes devinées ou chromatismes gardés à vérifier à l'oreille. Puis les décisions à prendre : début de boucle (proposer l'alternative avec `--boucle`), instruments selon le monde, rendu audio.
Ne pas comparer à une cible esthétique : l'utilisateur juge à l'oreille.

## Ce que ce skill ne fait pas
- Il n'écoute pas l'audio : une note manquée par la transcription est seulement devinée. Signalez chaque note devinée.
- Il ne fait pas le rendu audio.
- Il ne gère pas les changements de tempo voulus dans un morceau (un seul BPM).

Style des réponses : phrases courtes, voix active, une idée par phrase. Répondez dans la langue de l'utilisateur.
