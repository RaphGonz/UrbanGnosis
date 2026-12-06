#!/usr/bin/env python3
"""Nettoie les stems MIDI de Suno et les réduit à 8 voix façon SNES (Chrono Trigger).

Usage :
    python .claude/skills/musique-corriger/scripts/nettoyer_midi.py dump/test_recording --mode dorien
    python .claude/skills/musique-corriger/scripts/nettoyer_midi.py dump/x --mode lydien --tonique F --boucle 4:32

Entrée : un dossier de stems « ... (Bass).mid », « ... (Vocals).mid »...
Sortie : <dossier>/propre/<dossier>.mid (8 pistes), <dossier>.json (points de boucle), rapport.md.
Étapes : quantification, notes fantômes, octaves, fausses notes (mode), accords alignés sur la basse,
une note à la fois par voix, boucle à un nombre exact de mesures, allongement si trop court.
Réglages (voix, instruments, registres, seuils) : scripts/nettoyer_midi.json (à côté du script).
Dépendance : pip install mido
"""
import argparse, collections, json, math, statistics
from pathlib import Path
import sys
import mido
sys.stdout.reconfigure(encoding="utf-8")


TPB, MESURE = 480, 1920
NOMS = ["C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B"]
DEGRE_IONIEN = {"ionien": 0, "dorien": 2, "phrygien": 4, "lydien": 5, "mixolydien": 7, "eolien": 9}
STATS = collections.defaultdict(collections.Counter)


def nom(p):
    return f"{NOMS[p % 12]}{p // 12 - 1}"


def lire_stem(dossier, stem, programmes, batterie):
    """Sous-pistes d'un stem dont le programme est listé : [[(t, d, p, v)], ...]."""
    f = next(dossier.glob(f"*({stem}).mid"), None)
    if f is None:
        return []
    m = mido.MidiFile(f)
    pistes = []
    for t in m.tracks:
        t0, ouvertes, notes, prog, canal = 0, {}, [], 0, None
        for x in t:
            t0 += x.time
            if x.type == "program_change":
                prog = x.program
            if x.type == "note_on" and x.velocity > 0:
                ouvertes[x.note] = (t0, x.velocity)
                canal = x.channel
            elif x.type in ("note_off", "note_on") and x.note in ouvertes:
                s, v = ouvertes.pop(x.note)
                notes.append((s, t0 - s, x.note, v))
        if notes and prog in programmes and (canal == 9) == batterie:
            pistes.append(notes)
    return pistes


def tempo_median(dossier):
    f = next(dossier.glob("*.mid"))
    bpm = [mido.tempo2bpm(x.tempo) for t in mido.MidiFile(f).tracks for x in t if x.type == "set_tempo"]
    return round(statistics.median(bpm)) if bpm else 120


def decalage_global(onsets, maxi):
    return min(range(-maxi, maxi + 1), key=lambda s: sum(min((t + s) % 120, 120 - (t + s) % 120) for t in onsets))


def quantifier(t, d, g):
    droit, trio = round(t / 120) * 120, round(t / 160) * 160
    pas = 120
    if abs(t - trio) <= g["triolet_tolerance"] and abs(t - droit) >= g["triolet_si_ecart_droit"]:
        droit, pas = trio, 160
    fin = max(droit + pas, round((t + d) / pas) * pas)
    return droit, fin - droit


def ramener(p, lo, hi):
    while p < lo:
        p += 12
    while p > hi:
        p -= 12
    return p if p >= lo else p - 12 if p - 12 >= lo else p


def preparer(voix, dossier, cfg, decal):
    """Notes brutes d'une voix : fantômes retirés, quantifiées, dans le registre."""
    fa, bat, nv = cfg["fantomes"], voix["role"] == "batterie", voix["nom"]
    notes = {}
    for src in voix["sources"]:
        for piste in lire_stem(dossier, src["stem"], src["programmes"], bat):
            vmax = max(n[3] for n in piste)
            for t, d, p, v in piste:
                if bat:
                    if p not in voix["notes"] or v < fa["velocite_min_batterie"]:
                        STATS[nv]["fantômes"] += p in voix["notes"]
                        continue
                    d = 120
                elif d < fa["duree_min"] or v < fa["velocite_rel_min"] * vmax:
                    STATS[nv]["fantômes"] += 1
                    continue
                tq, dq = quantifier(t + decal, d, cfg["grille"])
                STATS[nv]["déplacées (grille)"] += tq != t + decal
                if not bat:
                    q = ramener(p, *voix["registre"])
                    STATS[nv]["octave (registre)"] += q != p
                    p = q
                k = (tq, p)
                notes[k] = max(notes.get(k, (0, 0)), (dq, v))
    return sorted((t, d, p, v) for (t, p), (d, v) in notes.items())


def par_attaque(notes):
    g = collections.defaultdict(list)
    for n in notes:
        g[n[0]].append(n)
    return g


def reduire(voix, notes, basse_attaques):
    role = voix["role"]
    if role == "accord":
        alignees = []
        for t, d, p, v in notes:
            proche = min(basse_attaques, key=lambda b: abs(b - t), default=t)
            if 0 < abs(proche - t) <= ALIGN:
                STATS[voix["nom"]]["alignées sur la basse"] += 1
                d, t = max(120, d + t - proche), proche
            alignees.append((t, d, p, v))
        notes = alignees
    sortie = []
    for t, groupe in sorted(par_attaque(notes).items()):
        if role == "batterie":
            sortie.append(min(groupe, key=lambda n: voix["notes"].index(n[2])))
        elif role == "bas":
            sortie.append(min(groupe, key=lambda n: n[2]))
        elif role == "haut":
            sortie.append(max(groupe, key=lambda n: n[2]))
        else:
            hauteurs = sorted({n[2] for n in groupe}, reverse=True)
            if len(hauteurs) > voix["rang"]:
                sortie.append(next(n for n in groupe if n[2] == hauteurs[voix["rang"]]))
        STATS[voix["nom"]]["retirées (une voix)"] += len(groupe) - 1
    return sortie


def corriger_sauts(voix, notes):
    lo, hi = voix["registre"]
    for i in range(1, len(notes) - 1):
        a, (t, d, p, v), b = notes[i - 1][2], notes[i], notes[i + 1][2]
        for q in (p - 12, p + 12):
            if abs(p - a) > 9 and abs(p - b) > 9 and lo <= q <= hi and abs(q - a) < abs(p - a) and abs(q - b) < abs(p - b):
                notes[i] = (t, d, q, v)
                STATS[voix["nom"]]["octave (saut isolé)"] += 1
                break
    return notes


def notes_confirmees(dossier, decal):
    """(case de double croche, classe de hauteur) jouées par au moins 2 stems : notes voulues par Suno."""
    vu = collections.defaultdict(set)
    for f in dossier.glob("*.mid"):
        for t in mido.MidiFile(f).tracks:
            t0 = 0
            for x in t:
                t0 += x.time
                if x.type == "note_on" and x.velocity > 0 and x.channel != 9:
                    vu[(round((t0 + decal) / 120), x.note % 12)].add(f.name)
    return {k for k, stems in vu.items() if len(stems) >= 2}


def corriger_gamme(voix, notes, gamme, tonique, basse):
    def triade(t):
        b = next((n[2] for n in reversed(basse) if n[0] <= t), None)
        if b is None or b % 12 not in gamme:
            return set()
        deg = sorted(gamme, key=lambda x: (x - tonique) % 12)
        i = deg.index(b % 12)
        return {deg[i], deg[(i + 2) % 7], deg[(i + 4) % 7]}

    for i, (t, d, p, v) in enumerate(notes):
        if p % 12 in gamme:
            continue
        if any((t // 120 + k, p % 12) in CONFIRMEES for k in (-1, 0, 1)):
            STATS[voix["nom"]]["hors mode gardé (plusieurs stems)"] += 1
            continue
        av = notes[i - 1][2] if i else None
        ap = notes[i + 1][2] if i + 1 < len(notes) else None
        if av is not None and ap is not None and d <= GARDE and p - av == ap - p and abs(p - av) == 1:
            STATS[voix["nom"]]["chromatisme gardé"] += 1
            continue
        cands = [q for q in (p - 1, p + 1) if q % 12 in gamme]
        tri = [q for q in cands if q % 12 in triade(t)]
        if len(tri) == 1:
            q = tri[0]
        elif ap is not None and ap > p and p + 1 in cands:
            q = p + 1
        else:
            q = p - 1 if p - 1 in cands else cands[0]
        notes[i] = (t, d, q, v)
        STATS[voix["nom"]][f"fausse note {NOMS[p % 12]}→{NOMS[q % 12]}"] += 1
    return notes


def triolets_isoles(nv, notes):
    """Un triolet seul dans son temps est une erreur de quantification : retour à la double croche."""
    par_temps = collections.Counter(t // TPB for t, _, _, _ in notes if t % 120)
    sortie = {}
    for t, d, p, v in notes:
        if t % 120 and par_temps[t // TPB] < 2:
            t, d = round(t / 120) * 120, max(120, round(d / 120) * 120)
            STATS[nv]["triolets isolés redressés"] += 1
        sortie[(t, p)] = (t, d, p, v)
    return sorted(sortie.values())


def monophonie(nv, notes):
    notes = triolets_isoles(nv, notes)
    sortie = []
    for i, (t, d, p, v) in enumerate(notes):
        if i + 1 < len(notes) and t + d > notes[i + 1][0]:
            d = notes[i + 1][0] - t
            STATS[nv]["raccourcies (une voix)"] += 1
        if d > 0:
            sortie.append((t, d, p, v))
    return sortie


def tonalite(pistes, basse, gamme_rel, forcee):
    poids = collections.Counter()
    for n in (n for ns in pistes for n in ns):
        poids[n[2] % 12] += n[1]
    pb = collections.Counter()
    for n in basse:
        pb[n[2] % 12] += n[1]
    tot, totb = sum(poids.values()) or 1, sum(pb.values()) or 1
    scores = sorted(((sum(poids[(t + i) % 12] for i in gamme_rel) / tot + 0.2 * pb[t] / totb, t) for t in range(12)), reverse=True)
    t = NOMS.index(forcee) if forcee else scores[0][1]
    return t, scores[:3]


def profil_mesure(voix_notes, b):
    """Hauteurs (pondérées par la durée, basse x 2), rythme de batterie, nombre de notes de mélodie."""
    h, r, mel = [0.0] * 12, [0.0] * 16, 0
    for nv, notes in voix_notes.items():
        for t, d, p, _ in notes:
            if b * MESURE <= t < (b + 1) * MESURE:
                if nv in BATTERIE:
                    r[(t % MESURE) // 120] += 1
                else:
                    h[p % 12] += d * (2 if nv == NOM_BASSE else 1)
                    mel += nv == NOM_MELODIE
    return h, r, mel


def cosinus(a, b):
    na, nb = math.hypot(*a), math.hypot(*b)
    return sum(x * y for x, y in zip(a, b)) / (na * nb) if na and nb else 0.0


def raccord(pr, a, b):
    """Ressemblance de la mesure a avec la mesure b : harmonie, rythme, présence de la mélodie."""
    (ha, ra, ma), (hb, rb, mb) = pr[a], pr[b]
    return 0.5 * cosinus(ha, hb) + 0.3 * cosinus(ra, rb) + 0.2 * (1 - abs(ma - mb) / max(ma, mb, 1))


def choisir_boucle(voix_notes, nb_mesures, cb):
    """Fin de boucle e = s + L. Bon raccord si la mesure e-1 ressemble à s-1 (ce qui précède le début)
    et si la mesure e ressemble à s (ce qui suit la fin dans l'original)."""
    pr = [profil_mesure(voix_notes, b) for b in range(nb_mesures + 1)]
    for L in cb["longueurs"]:
        cands = []
        for s in range(0, nb_mesures - L + 1):
            e = s + L
            termes = ([raccord(pr, e - 1, s - 1)] if s else []) + ([raccord(pr, e, s)] if e < nb_mesures else [])
            if termes:
                sc = statistics.mean(termes) + (cb["bonus_debut_phrase"] if s % cb["phrase_mesures"] == 0 else 0)
                cands.append((round(sc, 3), -s))
        if cands:
            sc, s = max(cands)
            return -s, L, sc, sorted(cands, reverse=True)[:4]
    L = max(x for x in cb["longueurs"] if x <= nb_mesures)
    return 0, L, None, []


def couper(notes, debut, fin):
    sortie = []
    for t, d, p, v in notes:
        if t >= fin:
            continue
        if t < debut < t + d:
            d = debut - t
        d = min(d, fin - t)
        if d > 0:
            sortie.append((t, d, p, v))
    return sortie


def main():
    global ALIGN, GARDE, BATTERIE, NOM_BASSE, NOM_MELODIE, CONFIRMEES
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("dossier")
    ap.add_argument("--mode", default="dorien")
    ap.add_argument("--tonique", help="ex. Bb ; sinon détectée")
    ap.add_argument("--boucle", help="morceau (tout le morceau Suno, défaut du JSON) | auto (meilleure boucle de 32/16/8 mesures) | DEBUT:LONGUEUR en mesures")
    ap.add_argument("--config", default=str(Path(__file__).with_suffix(".json")))
    a = ap.parse_args()
    cfg = json.loads(Path(a.config).read_text(encoding="utf-8"))
    dossier = Path(a.dossier)
    ALIGN, GARDE = cfg["alignement_basse"], cfg["chromatisme_garde_duree_max"]
    BATTERIE = {v["nom"] for v in cfg["voix"] if v["role"] == "batterie"}
    vb = next(v for v in cfg["voix"] if v["role"] == "bas")
    NOM_BASSE = vb["nom"]
    NOM_MELODIE = cfg["voix"][0]["nom"]

    bpm = tempo_median(dossier)
    onsets = [n[0] for v in cfg["voix"] for s in v["sources"] for pi in lire_stem(dossier, s["stem"], s["programmes"], v["role"] == "batterie") for n in pi]
    decal = decalage_global(onsets, cfg["grille"]["decalage_max"])
    CONFIRMEES = notes_confirmees(dossier, decal)
    brut = {v["nom"]: preparer(v, dossier, cfg, decal) for v in cfg["voix"]}

    gamme_rel = cfg["modes"][a.mode]
    tonique, scores = tonalite([brut[v["nom"]] for v in cfg["voix"] if v["role"] != "batterie"], brut[vb["nom"]], gamme_rel, a.tonique)
    gamme = {(tonique + i) % 12 for i in gamme_rel}

    final = {}
    basse = reduire(vb, brut[vb["nom"]], [])
    basse = corriger_gamme(vb, corriger_sauts(vb, basse), gamme, tonique, [])
    final[vb["nom"]] = basse = monophonie(vb["nom"], basse)
    attaques = sorted({n[0] for n in basse})
    for v in cfg["voix"]:
        if v is vb:
            continue
        ns = reduire(v, brut[v["nom"]], attaques)
        if v["role"] != "batterie":
            ns = corriger_gamme(v, corriger_sauts(v, ns), gamme, tonique, basse)
        final[v["nom"]] = monophonie(v["nom"], ns)

    nb = math.ceil(max(t + d for ns in final.values() for t, d, _, _ in ns) / MESURE)
    choix = a.boucle or cfg["boucle"]["defaut"]
    if choix == "morceau":
        s, L, sc, top = 0, nb, None, []
    elif choix != "auto":
        s, L = map(int, choix.split(":"))
        sc, top = None, []
    else:
        s, L, sc, top = choisir_boucle(final, nb, cfg["boucle"])
    deb, fin = s * MESURE, (s + L) * MESURE
    final = {k: couper(ns, deb, fin) for k, ns in final.items()}

    # La dernière mesure mène à la première : la basse ne finit pas sur la note d'arrivée.
    menee = None
    premiere = next((n for n in final[NOM_BASSE] if n[0] >= deb), None)
    derniere = final[NOM_BASSE][-1] if final[NOM_BASSE] else None
    if premiere and derniere and derniere[0] >= fin - MESURE and derniere[2] % 12 == premiere[2] % 12:
        deg = sorted(gamme, key=lambda x: (x - premiere[2]) % 12)
        q = derniere[2] - (12 - (deg[-1] - premiere[2]) % 12)
        if q < vb["registre"][0]:
            q += 12
        final[NOM_BASSE][-1] = (derniere[0], derniere[1], q, derniere[3])
        menee = f"dernière note de basse {nom(derniere[2])} → {nom(q)} (degré sous {NOMS[premiere[2] % 12]})"

    # Sans intro : le fichier commence au début de la boucle, pour boucler tel quel dans n'importe quel lecteur.
    origine = s
    if not cfg["boucle"]["garder_intro"]:
        final = {k: [(t - deb, d, p, v) for t, d, p, v in ns if t >= deb] for k, ns in final.items()}
        fin, deb, s = fin - deb, 0, 0

    # Trop court : A A' (reprise, mélodie à l'octave si le registre le permet).
    sec_mesure = 4 * 60 / bpm
    allonge = False
    if L * sec_mesure < cfg["boucle"]["duree_min_s"]:
        mel = cfg["voix"][0]
        for k, ns in final.items():
            haut = k == mel["nom"] and all(p + 12 <= 96 for _, _, p, _ in ns)
            final[k] = ns + [(t + L * MESURE, d, p + (12 if haut else 0), v) for t, d, p, v in ns if t >= deb]
        L, fin, allonge = L * 2, fin + L * MESURE, True

    # Écriture
    sortie = dossier / "propre"
    sortie.mkdir(exist_ok=True)
    mode_txt = f"{NOMS[tonique]} {a.mode}"
    def ecrire(notes_voix, fin, marques, chemin):
        mid =mido.MidiFile(type=1, ticks_per_beat=TPB)
        t0 = mido.MidiTrack()
        t0 += [mido.MetaMessage("track_name", name=dossier.name),
               mido.MetaMessage("set_tempo", tempo=mido.bpm2tempo(bpm)),
               mido.MetaMessage("time_signature", numerator=4, denominator=4),
               mido.MetaMessage("key_signature", key=NOMS[(tonique - DEGRE_IONIEN[a.mode]) % 12]),
               mido.MetaMessage("text", text=f"Mode : {mode_txt}")]
        pos = 0
        for t, txt in marques:
            t0.append(mido.MetaMessage("marker", text=txt, time=t - pos))
            pos = t
        t0.append(mido.MetaMessage("end_of_track", time=0))
        mid.tracks.append(t0)
        for i, v in enumerate(cfg["voix"], 1):
            tr = mido.MidiTrack()
            c = v["canal"]
            tr += [mido.MetaMessage("track_name", name=f"{i} {v['nom']} - {v['instrument']}"),
                   mido.MetaMessage("instrument_name", name=v["instrument"]),
                   mido.Message("program_change", channel=c, program=v["programme"]),
                   mido.Message("control_change", channel=c, control=7, value=v["volume"]),
                   mido.Message("control_change", channel=c, control=91, value=v["echo"])]
            ev = []
            for t, d, p, vel in notes_voix[v["nom"]]:
                ev += [(t + d, 0, p, 0), (t, 1, p, max(40, min(110, vel)))]
            pos = 0
            for t, on, p, vel in sorted(ev):
                tr.append(mido.Message("note_on" if on else "note_off", channel=c, note=p, velocity=vel, time=t - pos))
                pos = t
            tr.append(mido.MetaMessage("end_of_track", time=max(0, fin - pos)))
            mid.tracks.append(tr)
        mid.save(chemin)

    f_mid = sortie / f"{dossier.name}.mid"
    ecrire(final, fin, [(deb, "Boucle debut"), (fin, "Boucle fin")], f_mid)
    # Fichier d'écoute : intro + boucle deux fois, pour entendre le raccord fin → début.
    ecoute = {k: ns + [(t + L * MESURE, d, p, v) for t, d, p, v in ns if t >= deb] for k, ns in final.items()}
    ecrire(ecoute, fin + L * MESURE, [(deb, "Boucle debut"), (fin, "Raccord")], sortie / f"{dossier.name}_ecoute.mid")

    def point(mes):
        sec = mes * sec_mesure
        return {"mesure": mes, "temps": mes * 4, "ticks": mes * MESURE, "secondes": round(sec, 6), "echantillons_44100": round(sec * 44100)}

    boucle = {"fichier": f_mid.name, "bpm": bpm, "mesure": "4/4", "tonalite": mode_txt, "mesures": s + L,
              "debut": point(s), "fin": point(s + L), "longueur_mesures": L,
              "godot": {"ogg_loop_offset": point(s)["secondes"],
                        "wav_loop_begin": point(s)["echantillons_44100"], "wav_loop_end": point(s + L)["echantillons_44100"]}}
    (sortie / f"{dossier.name}.json").write_text(json.dumps(boucle, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    r = [f"# Nettoyage MIDI : {dossier.name}", "",
         f"- Tempo : {bpm} BPM constant (médiane de la carte de tempo Suno). Mesure 4/4.",
         f"- Décalage global des attaques : {decal:+d} ticks (Suno joue en avance).",
         f"- Tonalité : {mode_txt}. Meilleurs candidats : " + ", ".join(f"{NOMS[t]} ({sc_:.2f})" for sc_, t in scores),
         f"- Boucle : mesures {origine} → {origine + L} du morceau Suno ({L} mesures) ; dans le fichier : {point(s)['secondes']:.3f} s → {point(s + L)['secondes']:.3f} s"
         + (" (intro gardée)" if s else " (intro retirée : le fichier entier est la boucle)" if origine else " (le fichier entier est la boucle)")
         + (f", score de raccord {sc}" if sc is not None else " (morceau entier)" if choix == "morceau" else " (imposée)") + (", allongée A A'" if allonge else ""),
         f"- Candidats (score, -début) : {top}" if top else "",
         f"- Raccord fin → début : {menee or 'basse inchangée'}", "", "## Voix", ""]
    for i, v in enumerate(cfg["voix"], 1):
        ns = final[v["nom"]]
        rng = f"{nom(min(n[2] for n in ns))}–{nom(max(n[2] for n in ns))}" if ns and v["role"] != "batterie" else "-"
        det = ", ".join(f"{k} {n}" for k, n in sorted(STATS[v["nom"]].items()))
        r.append(f"{i}. **{v['nom']}** ({v['instrument']}, GM {v['programme']}, canal {v['canal'] + 1}) : {len(ns)} notes, {rng}. {det}")
    (sortie / "rapport.md").write_text("\n".join(x for x in r if x is not None) + "\n", encoding="utf-8")
    print("\n".join(r))
    print(f"\n{f_mid}")


if __name__ == "__main__":
    main()
