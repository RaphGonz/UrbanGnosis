---
name: musique-composer
description: Aide à composer une musique de jeu avec Suno - choisit mode, tempo et instruments selon le lieu (style Chrono Trigger), écrit les entrées Suno prêtes à copier (Style, Exclude, Lyrics) pour une musique calme, minimale, en boucle et facile à séparer en stems, puis guide l'export MIDI. Pour tout prompt Suno ou toute nouvelle musique de fond. La correction du MIDI obtenu se fait ensuite avec musique-corriger.
---

# Composer une musique de jeu avec Suno
Circuit complet :

```
musique-composer : lieu → mode, tempo, instruments → prompt Suno → générations → BPM manuel → stems → Get MIDI
musique-corriger : stems MIDI → 8 voix SNES, mode, boucle exacte → rendu audio par l'utilisateur → Godot
```
But de ce skill : donner 3 champs Suno prêts à copier. La musique doit être petite, calme et répétitive. Elle ne doit pas devenir épique. Elle doit pouvoir être séparée en stems propres.

## 1. Ce que l'utilisateur donne
- Le lieu ou le moment du jeu (exemple : prologue, centrale, menu, boutique).
- Une ambiance en quelques mots.
- Optionnel : tempo, instrument préféré, mode.

Si une information manque, choisissez une valeur par défaut. Ne posez pas de question.

## 2. Choisir mode et couleur (Urban Gnosis)
Lisez `analyse-musique-chrono-trigger.md` à la racine du projet, §7 « Une identité sonore par époque » : chaque monde a un mode et un instrument signature (ex. centrale = dorien, cuivres + boîte à musique ; fontaine = lydien, harpe + flûte ; égouts = dorien, basse + marimba). Reprenez ce mode. Notez-le : musique-corriger en aura besoin (`--mode`).
- Le leitmotiv (thème de 4–5 notes) revient dans chaque monde, dans le mode du monde.
- Côté Suno, décrivez le mode avec des mots simples : `dorian` passe bien ; sinon `minor key with a bright sixth` (dorien), `dreamy raised fourth` (lydien), `dark flat second` (phrygien).
- Les vrais timbres SNES (cordes, chœur, harpe…) sont posés après, dans le MIDI corrigé. Dans Suno, restez sur des instruments simples et séparables.

## 3. Règles d'écriture du champ Style
1. Commencez par : `simple 16-bit chiptune background music, instrumental`.
2. Donnez un tempo précis. Défaut : 80 à 100 BPM.
3. Donnez 2 ou 3 mots d'ambiance **calmes** : `calm`, `light`, `gentle`, `quirky`, `cozy`, `slightly mysterious`.
4. Ajoutez toujours : `small and minimal, loopable`.
5. Écrivez : `Only N instruments:` avec N = 3 ou 4. Nommez **un instrument par rôle** :
   - mélodie : `soft square-wave lead with a simple catchy melody` (ou flûte, piano doux)
   - basse : `plucky bass in steady quarter notes`
   - accords (optionnel) : `quiet marimba chords` (ou piano électrique doux, harpe)
   - rythme : `light hi-hat and soft kick` (ou `no drums`)
6. Ajoutez toujours : `Same energy from start to end, no build-up.`
7. Terminez par le son : `Dry, soft retro SNES tone`.
8. Restez sous 500 caractères. Écrivez le champ en anglais.

### Mots interdits dans Style (ils rendent la musique épique)
`JRPG`, `theme`, `epic`, `tense`, `heroic`, `battle`, `adventure`, `climax`, `full band`, `orchestra`, `cinematic`, `taiko`, `choir`, `strings`, `brass`, `powerful`, `driving`, `dramatic`, `octave higher`.

Pas de nom d'artiste, de compositeur ou de jeu : Suno les refuse.

## 4. Champ Exclude styles
Base fixe, à garder toujours :

```
epic, cinematic, orchestral, heroic, dramatic, build-up, crescendo, climax,
choir, strings, brass, taiko, big drums, reverb, vocals
```
Ajoutez les instruments que l'utilisateur ne veut pas.

## 5. Champ Lyrics
Forme courte A A B A. Pas de balise `[Climax]`, `[Bridge]`, `[Build]`, `[Drop]`, `[Full band]`.

```
[Instrumental]
[Melody A]
[Melody A]
[Melody B]
[Melody A]
[End]
```

## 6. Format de la réponse
1. Une phrase : ce que le prompt vise (lieu, mode, tempo).
2. Les 3 champs dans 3 blocs de code : **Style**, **Exclude styles**, **Lyrics**.
3. 2 à 4 puces courtes : pourquoi ces choix.
4. Une ligne de réglage :
   - trop chargé → enlevez l'instrument d'accords (3 instruments) ;
   - trop vide → ajoutez un instrument d'accords doux ;
   - trop sérieux → ajoutez `quirky` ou `playful`, baissez à 85 BPM ;
   - trop joyeux → remplacez par `slightly melancholic`, `minor key`.
5. Les rappels d'export (§9), seulement si l'utilisateur n'a pas encore ses MIDI.

Style de la réponse : phrases courtes, voix active, une idée par phrase. Répondez dans la langue de l'utilisateur. Les champs Suno restent en anglais.

## 7. Variantes par usage de jeu
| Usage | Tempo | Ambiance | Rythme |
| --- | --- | --- | --- |
| Exploration, village | 85–100 | calm, light | light hi-hat, soft kick |
| Menu, écran titre | 70–85 | gentle, cozy | no drums |
| Boutique | 95–110 | playful, quirky | light shaker |
| Lieu étrange | 75–90 | slightly mysterious | soft clicks |
| Combat simple | 120–135 | bouncy, upbeat | snappy snare (garder « no build-up ») |
| Moment triste | 65–80 | slightly melancholic | no drums |

Même pour un combat, gardez les mots interdits hors du Style.

## 8. Conseils pour les stems
- Chaque instrument dans un registre différent : la séparation est plus propre.
- Un lead à onde carrée ou une flûte se sépare bien des accords.
- Pas de pad long sous la mélodie : il salit le stem de la mélodie.
- Conseillez 4 à 6 générations et de garder seulement la meilleure mélodie.

## 9. Exporter le MIDI
1. **Régler un BPM manuel avant d'extraire les stems.** Sinon les notes ne tombent pas sur la grille.
2. Dans Suno Studio : extraire les stems, puis « Get MIDI » sur chaque stem utile (mélodie, basse, accords, batterie). Coût : environ 10 crédits par stem, offre Premier.
3. Déposer les .mid dans `dump/<morceau>/`, sans les renommer (le nom du stem entre parenthèses sert au tri).
4. Le MIDI de Suno est une **transcription** : erreurs d'octave, notes fantômes, durées imprécises, tempo qui flotte. C'est normal : musique-corriger s'en charge, avec le mode choisi au §2.
