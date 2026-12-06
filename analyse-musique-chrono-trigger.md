# Chrono Trigger — Analyse stylistique de la musique

*Version 1 — 6 décembre 2026. Objectif : reproduire le style pour Urban Gnosis (GDD § 15).*

## Comment lire ce document

- **[V]** = donnée vérifiée dans une source (analyse publiée, transcription Hooktheory).
- **[O]** = analyse à l'oreille ou tendance générale du style. Vérifiez au clavier avant de copier.
- Les degrés sont en chiffres romains. Minuscule = accord mineur. Exemple en la mineur : i = Am, iv = Dm, bVI = F, bVII = G.

---

## 1. Le contexte technique : la puce SPC700

Le style vient en grande partie de la machine. Si vous ignorez ces limites, le résultat sonne « orchestre moderne », pas « Chrono Trigger ».

| Limite | Effet sur le style |
|---|---|
| **8 voix** en même temps, bruitages compris | Textures de 4 à 6 voix. Chaque voix a un rôle clair : basse, accord, arpège, mélodie, percussion. |
| **64 Ko de RAM audio** pour le driver, les samples et la partition | Samples très courts (souvent < 1 s), en boucle. Peu d'instruments par morceau (6 à 8). |
| **Compression BRR** (ADPCM) | Grain un peu sale, aigus fragiles. |
| **Filtre gaussien** sur toute la sortie | Son doux, aigus atténués, « feutré ». C'est le grain SNES. |
| **Écho matériel** : délai, feedback, filtre FIR à 8 coefficients | L'espace vient de l'écho, pas d'une réverbe. Mitsuda l'utilise beaucoup (Zeal, End of Time, forêt). |
| **ADSR** par voix | Attaques nettes, longues tenues avec release court. |
| **Générateur de bruit**, modulation de hauteur | Vent, cymbales, effets d'ambiance (2300 AD). |

Conséquence pratique : **écrivez peu de notes, mais des notes riches** (accords à 9e, arpèges, écho).

---

## 2. Les compositeurs

- **Yasunori Mitsuda** : presque toute la bande-son. Il voulait une musique « d'un monde imaginaire », hors de tout genre établi. **[V]**
- **Nobuo Uematsu** : une dizaine de morceaux, après la maladie de Mitsuda : *Silent Light* (End of Time), *Mystery of the Past*, *People Without Hope*, *Bike Chase*, *Underground Sewer*, *Primitive Mountain*, *Burn! Bobonga!*, *Tyran Castle*, *Sealed Door*. **[V]**
- **Noriko Matsueda** : *Boss Battle 1*, arrangé par Uematsu. **[V]**
- Mitsuda utilise des **leitmotivs du thème principal** dans d'autres morceaux pour unifier la bande-son. **[V]**

Différence utile : Mitsuda = harmonies jazz/modales, influences celtiques et du monde, textures. Uematsu = mélodies plus directes, rythmes plus « rock / marche », forme plus classique de JRPG. **[O]**

---

## 3. L'harmonie de Mitsuda

### 3.1 Les accords

Mitsuda emploie rarement des triades nues. Les couleurs typiques :

| Accord | Effet | Usage |
|---|---|---|
| **m9** (ex. Ebm9 = Eb Gb Bb Db F) | mélancolie douce, flottante | forêts, mystère |
| **m7** | mineur « jazz », moins dramatique | ponts, basses descendantes |
| **maj7**, **maj9** | nostalgie, lumière | villes, souvenirs |
| **add9**, **sus2** | ouvert, « celtique » | thèmes pastoraux |
| **sus4 → majeur** | tension puis résolution | fins de phrases héroïques |
| **7sus4**, **9sus4** | dominante adoucie | transitions |
| **Accords renversés** (basse sur tierce ou quinte) | basse mélodique, conduite fluide | *World Revolution* utilise des renversements, des accords add et des accords empruntés. **[V]** |
| **Accords étendus** et **dominantes secondaires** | groove funk / fusion | *Robo's Theme*. **[V]** |

### 3.2 Les procédés

1. **Oscillation de deux accords sans tonique.** *Secret of the Forest* alterne **iv9 – v9** (Ebm9 – Fm9 en si bémol mineur), un accord toutes les 2 mesures. La tonique n'arrive pas. L'harmonie flotte. **[V]**
2. **Tonique retardée.** Dans le même morceau, la tonique apparaît seulement dans le pont : **i7 – vi7 – iv7 – v7** (Bbm7 – Gm7 – Ebm7 – Fm7). **[V]** Gardez la tonique pour le moment fort.
3. **v mineur au lieu de V majeur.** Pas de sensible. Le son est modal (éolien / dorien), pas classique. **[V]** (Secret of the Forest)
4. **Fausse relation.** Sol bémol à la basse contre sol bécarre dans l'aigu. Effet étrange, « magique ». **[V]** (Secret of the Forest)
5. **Basse descendante** qui suit la mélodie descendante. **[V]**
6. **Modulation vers la dominante** pour le thème A, retour à la tonique pour la reprise. **[V]**
7. **Dominante qui relance la boucle** : ii-ou-v m7 → V7 juste avant la reprise (Cm7 → F7 dans Secret of the Forest). **[V]**

### 3.3 Les modes **[O]**

| Mode | Note caractéristique | Progression type (en la) | Couleur CT |
|---|---|---|---|
| **Éolien** | b6, b7 | i – bVI – bVII – i (Am F G Am) | épique, mélancolique, batailles |
| **Dorien** | 6 majeure | i – IV (Am D) ; i7 – IV7 | mystère, groove, forêt |
| **Mixolydien** | b7 | I – bVII – IV – I (A G D A) | héroïque, celtique, Frog |
| **Lydien** | #4 | I – II (A B) | merveilleux, Zeal, magie |
| **Phrygien** | b2 | i – bII (Am Bb) | menace, Magus, antagonistes |

### 3.4 Progressions prêtes à l'emploi **[O]**

Ce sont des patrons du style, pas des transcriptions.

| Usage | Progression | Exemple |
|---|---|---|
| Mystère / donjon calme | iv9 – v9 (en boucle) | Dm9 – Em9 (en la mineur) |
| Mélancolie | i(add9) – bVImaj7 – bIIImaj7 – bVII | Am(add9) – Fmaj7 – Cmaj7 – G |
| Héroïque | I – bVII – IV – I, fin sus4 → I | D – C – G – D, Dsus4 – D |
| Nostalgie | Imaj7 – iii7 – vi7 – IVmaj7 – V7sus4 | Cmaj7 – Em7 – Am7 – Fmaj7 – G7sus4 |
| Bataille | i – bVI – bVII – i (basse en croches) | Am – F – G – Am |
| Menace | i – bII – i (pédale de tonique) | Am – Bb/A – Am |
| Pont lyrique | i7 – vi7 – iv7 – v7 (basse descendante) | Am7 – F#m7b5 – Dm7 – Em7 |
| Funk (Robo) | I7 – IV9 avec dominante secondaire | A7 – D9 – (B7 – E7) |

---

## 4. La mélodie **[O]**

- **Pentatonique d'abord.** Les mélodies restent chantables. Les notes modales (6 dorienne, #4 lydienne) arrivent sur les temps forts pour donner la couleur.
- **Notes longues** sur une 9e ou une 7e de l'accord. Cette tension douce est la signature de Mitsuda.
- **Ornements celtiques** : petites notes (grace notes), mordants, glissés vers la note longue. Mitsuda joue aussi du bouzouki irlandais. **[V]**
- **Phrases de 4 mesures**, souvent question / réponse (A – A').
- **Ambitus étroit** pour les thèmes de personnage, plus large pour les thèmes d'époque.
- **Leitmotiv** : réutilisez 3 à 5 notes du thème principal dans d'autres morceaux, avec un autre rythme ou un autre mode.

---

## 5. Le rythme et la forme

- **Ostinato de percussions constant** sur tout le morceau. Dans *Secret of the Forest*, le motif de batterie ne change pas. **[V]**
- **Arpèges rapides sur accords lents** : le mouvement vient de l'arpège, pas du changement d'accord. **[V]**
- **Basse active** : elle soutient l'harmonie, mais elle a aussi des motifs et parfois un solo. **[V]**
- **Mesure** : 4/4 la plupart du temps. *Schala's Theme* : 4/4, 82 BPM. **[V]** Les berceuses et thèmes de boîte à musique sont souvent en 3/4 ou 6/8. **[O]**
- **Forme en boucle** (morceau type de 2 min) : Intro 8 mes. → A 8 mes. → B 8 mes. → A' (climax) 8 mes. → Pont 8 + 2 mes. → boucle. **[V]** (Secret of the Forest, cycle de 2 min 13)
- **Texture en crescendo** : 2 instruments au début, puis on ajoute, maximum au A', puis on retire au pont. **[V]**

### Tempos typiques **[O]**

| Type | BPM |
|---|---|
| Ballade, thème triste | 70 – 90 |
| Ville, forêt, exploration | 90 – 120 |
| Thème héroïque | 110 – 130 |
| Bataille normale | 140 – 170 |
| Course, poursuite | 160 – 190 |

---

## 6. L'orchestration (palette d'instruments)

| Instrument | Rôle |
|---|---|
| **Flûte japonaise** (type shakuhachi) | mélodie principale, souffle, vibrato **[V]** |
| **Harpe** (ou instrument proche) | arpèges montants de 4 notes **[V]** |
| **Basse** (synthé ou fretless) | harmonie + contre-chant **[V]** |
| **Taiko, tambourin** | ostinato **[V]** |
| **Cordes** | nappe, puis mélodie au climax **[V]** |
| **Chœur synthétique grave** | entrée aux climax **[V]** |
| **Piano** | thème B, harmonie du pont **[V]** |
| Cuivres synthétiques | thèmes héroïques, batailles **[O]** |
| Orgue d'église | Magus, antagonistes **[O]** |
| Clavecin, boîte à musique, cloches | Zeal, Schala, magie **[O]** |
| Marimba, vibraphone, guitare acoustique | villages, ambiance légère **[O]** |
| Slap bass, guitare funk, cuivres courts | Robo **[O]** |
| Nappe de synthé + bruit (vent) | 2300 AD, monde en ruine **[O]** |

---

## 7. Une identité sonore par époque

C'est le principe le plus utile pour Urban Gnosis. Mitsuda a conçu chaque époque comme un « monde musical » distinct : le joueur entend que le temps change. **[V]**

| Époque | Couleur | Procédés **[O]** |
|---|---|---|
| 65 000 000 av. J.-C. | tribal, primitif | percussions, chants, peu d'harmonie (*Primitive Mountain*, *Burn! Bobonga!*) |
| 12 000 av. J.-C. (Zeal) | éthéré, céleste | lydien, clavecin, flûte, beaucoup d'écho (*Corridors of Time*) |
| 600 ap. J.-C. | médiéval, celtique | mixolydien, flûte, cornemuse synthé (*Wind Scene*) |
| 1000 ap. J.-C. | pastoral, lumineux | majeur avec add9, guitare, cordes |
| 2300 ap. J.-C. | ruine, froid | nappes, bruit, dissonance douce, peu de mélodie (*People Without Hope*) |
| End of Time | suspendu | texture très vide, tempo lent (*Silent Light*) |

---

## 8. Fiches de morceaux

### Secret of the Forest — **[V]**
- Tonalité : si bémol mineur. Thème A en fa mineur (dominante). Reprise en si bémol mineur.
- Intro et thèmes : Ebm9 – Fm9 (iv9 – v9), 2 mesures chacun.
- Reprise : mêmes accords + accord de passage dissonant, puis Cm7 – F7 vers le pont.
- Pont : Bbm7 – Gm7 – Ebm7 – Fm7.
- Instruments : harpe (arpèges), basse, flûte japonaise, taiko + tambourin, cordes, chœur grave, piano.

### Schala's Theme
- 4/4, 82 BPM, accords de 7e et accords add. **[V]**
- Texture de boîte à musique, mineur, mélodie en notes conjointes. **[O]**

### Robo's Theme
- Accords étendus (9e, 11e, 13e), dominantes secondaires. **[V]**
- Groove funk / fusion années 70 : basse syncopée en doubles croches, contretemps. **[O]**

### World Revolution
- Renversements, accords add, accords empruntés, accords de 7e. Environ 92 % de notes diatoniques. **[V]**
- Morceau de bataille : basse ostinato en croches, cuivres en accords plaqués. **[O]**

### Thème principal (Chrono Trigger) — **[O]**
- Intro : tic-tac d'horloge + ostinato de synthé, puis thème héroïque aux cuivres.
- Thème en majeur, saut de quarte / quinte au départ, rythme pointé de marche.
- Esprit années 70 (une critique parle d'une forte influence 70s pour la version orchestre). **[V]**

---

## 9. Mixage « son SNES »

1. **Rééchantillonnez** chaque sample à 32 kHz ou moins. Boucles courtes.
2. **Filtre passe-bas** doux sur le master (environ 8 – 12 kHz) pour imiter le filtre gaussien.
3. **Écho, pas de réverbe** : 1 délai de 100 à 250 ms, feedback 30 à 50 %, filtré dans les aigus. Mettez-le sur la flûte, la harpe et les nappes. Pas sur la basse.
4. **Panoramique simple** : basse et batterie au centre, arpège et mélodie un peu à gauche / droite.
5. **Pas de compression forte**, pas de limiteur agressif. Dynamique par les vélocités et l'ADSR.
6. **Maximum 8 voix**. Comptez les voix. Si vous dépassez, supprimez.

### Outils
- **chipsynth SFC** (Plogue) : recrée la façon dont la SNES joue vos samples (écho, BRR, gaussien).
- **SNESGSS**, **Furnace**, **C700** : trackers / plugins pour écrire en vraies contraintes SPC700.
- Pour écouter les instruments sans compression : la restauration de l'OST par Mathew Valente (TSSF).

---

## 10. Recette : composer un morceau « à la Chrono Trigger »

1. Choisissez **un mode** (tableau 3.3) selon l'ambiance du lieu.
2. Écrivez **2 accords enrichis** (m9, maj7, add9) sans la tonique. Bouclez-les toutes les 2 mesures.
3. Ajoutez un **arpège de harpe** (4 notes montantes) et une **basse** qui bouge.
4. Ajoutez un **ostinato de percussions** qui ne change pas.
5. Écrivez une **mélodie pentatonique de 8 mesures** pour flûte. Mettez des notes longues sur les 9es et les 7es.
6. Écrivez un **thème B** de 8 mesures sur un autre instrument (piano).
7. **Reprise A'** : ajoutez cordes et chœur. Ajoutez un accord de passage et une dominante (v7 → V7).
8. **Pont** : présentez enfin la tonique, basse descendante. Retirez des instruments.
9. **Boucle** sans coupure vers l'intro.
10. Mixez avec la section 9. Vérifiez : 8 voix maximum.

---

## 11. Application à Urban Gnosis

### 11.1 Une identité par réseau (comme une identité par époque)

| Monde | Mode | Instrument signature | Procédé **[proposition]** |
|---|---|---|---|
| Prologue — Poste source (Foudre) | phrygien | synthé lead + orgue | pédale de tonique, bII menaçant, bruit blanc pour les arcs |
| Ch. 1 — Centrale chaud / froid (Thermique) | dorien | cuivres + boîte à musique | deux couches qui alternent : chaud (cuivres) / froid (cloches, écho long) |
| Ch. 2 — Fontaine / Château d'eau (Eau) | lydien | harpe + flûte | arpèges en cascade, écho long, Secret of the Forest comme modèle |
| Ch. 3 — Tranchée ouverte (Travaux) | mixolydien | basse funk + percussions métal | groove type Robo, rythme de marteau-piqueur en ostinato |
| Ch. 4 — Bassin chimique | éolien + fausse relation | synthé « bulles » + clarinette | accords m9, chromatisme, notes qui « fuient » |
| Ch. 5 — Bureaux d'étude | ionien maj7 | piano électrique + vibraphone | jazz d'ascenseur, ii7 – V7 – Imaj7, ironie |
| Datacenter | lydien froid | nappes + arpège synthé | ambient type 2300 AD / End of Time |
| Poste de détente gaz | phrygien | souffle, flûte grave | sifflements filtrés, tempo lent |
| Égouts / Grand Collecteur | dorien | basse + gouttes (marimba) | groove lent, écho court, clin d'œil à *Underground Sewer* |
| Finale — Hôtel de Ville | éolien → majeur | tout l'orchestre + leitmotiv | reprise du thème principal du jeu, fin sus4 → I |

Leitmotiv : écrivez **un thème principal de 4 à 5 notes** pour Urban Gnosis. Placez-le dans chaque monde, avec le mode du monde.

### 11.2 Fiche de style commune pour Suno

Suno refuse les noms d'artistes et de jeux dans le style. Utilisez des descripteurs :

```
16-bit SNES JRPG soundtrack, SPC700 sample-based, soft gaussian-filtered tone,
hardware echo delay, 8-voice limit, short looping samples,
jazz-fusion harmony (minor 9th, major 7th, add9 chords), modal,
pentatonic flute melody, harp arpeggios, melodic fretless bass,
steady percussion ostinato, instrumental, seamless loop
```

Ajoutez une ligne par monde, par exemple :
- Eau : `lydian mode, cascading harp arpeggios, Japanese flute lead, long echo, 100 BPM, dreamy forest-temple mood`
- Travaux : `mixolydian, 70s funk groove, slap bass, metallic percussion ostinato, brass stabs, 118 BPM`
- Bataille : `aeolian, i–bVI–bVII progression, driving eighth-note bass, synth brass, 160 BPM, heroic`

Durée des boucles : 1 min 30 à 2 min 15, avec retour propre vers l'intro.

---

## Sources

- Jason Yu, *Deconstructing "Secret of the Forest"*, Game Developer.
- *Music of Chrono Trigger*, Wikipedia.
- Hooktheory TheoryTab : *Schala's Theme*, *Robo's Theme*, *World Revolution*.
- Fiche Sony SPC700 et fiche OST Chrono Trigger (bosnan.vercel.app).
- Plogue, chipsynth SFC.
- Nintendo Life, restauration de l'OST par Mathew Valente.
