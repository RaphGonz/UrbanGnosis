#!/usr/bin/env python3
"""Fiche de suivi : petit serveur local + page (outils/suivi/index.html).

Lancer : double-clic sur SUIVI.bat (ou python outils/suivi/serveur.py). Ouvre http://127.0.0.1:8765.
Vérifier sans lancer : python outils/suivi/serveur.py --verifier

Tâches écrites à la main : suivi/plan.json. Cases cochées : suivi/coches.json.
Listes calculées à partir de data/ (rien d'écrit en dur) :
  sprites de la recrue (data/sprites.json, poses × directions), portraits (emotions),
  ennemis du chapitre (data/ennemis.json), musiques et sons (data/audio.json), effets visuels des techs.
État d'un élément calculé : a_faire → livre (fichier dans entrees/<étape>/) → integre (présent dans data/).
"""
import json, sys, threading, webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

RACINE = Path(__file__).resolve().parent.parent.parent
ICI = Path(__file__).resolve().parent
PLAN, COCHES = RACINE / "suivi" / "plan.json", RACINE / "suivi" / "coches.json"
PORT = 8765
IMAGES = (".png", ".gif", ".jpg", ".jpeg", ".webp")
SONS = (".wav", ".ogg", ".mp3", ".flac")


def lire(chemin, defaut=None):
    try:
        return json.loads(Path(chemin).read_text(encoding="utf-8"))
    except FileNotFoundError:
        return defaut


def a_des(dossier, ext):
    return dossier.is_dir() and any(p.suffix.lower() in ext for p in dossier.iterdir())


def nom(textes, d, defaut):
    t = textes.get(d.get("nom", ""), "") if d else ""
    t = t.strip("«» ") if t else t
    return t if t and not t.startswith("[") else defaut


def grille_sprites(etape, pour, titre, poses, directions, sprites):
    anims = set()
    for s in sprites.get("sprites", []):
        if s["pour"] == pour:
            anims |= {a["nom"] for a in s["animations"]}
    base = RACINE / "entrees" / etape / "images" / "sprites" / pour
    lignes = []
    for p in poses:
        cellules = []
        for d in (directions if p["directions"] else [None]):
            n = f"{p['nom']}_{d}" if d else p["nom"]
            dossier = base / p["nom"] / d if d else base / p["nom"]
            etat = "integre" if n in anims else "livre" if a_des(dossier, IMAGES) else "a_faire"
            cellules.append({"dir": d or "", "etat": etat,
                             "chemin": dossier.relative_to(RACINE).as_posix() + "/01.png"})
        lignes.append({"pose": p["nom"], "cellules": cellules})
    return {"type": "grille", "titre": titre, "id": f"{etape}.sprites.{pour}",
            "colonnes": directions, "lignes": lignes, "qui": "toi"}


def grille_portraits(etape, pour, titre, sprites):
    faits = {}
    for p in sprites.get("portraits", []):
        if p["pour"] == pour:
            faits = p["emotions"]
    base = RACINE / "entrees" / etape / "images" / "portraits" / pour
    cellules = []
    for e in sprites.get("emotions", []):
        f = base / f"{e}.png"
        etat = "integre" if e in faits else "livre" if f.exists() else "a_faire"
        cellules.append({"dir": e, "etat": etat, "chemin": f.relative_to(RACINE).as_posix()})
    return {"type": "grille", "titre": titre, "id": f"{etape}.portraits.{pour}",
            "colonnes": sprites.get("emotions", []), "lignes": [{"pose": "portrait", "cellules": cellules}], "qui": "toi"}


def tache_audio(etape, id_audio, audio, texte, dossier_etape=None):
    d = next((x for x in audio.get("musiques", []) + audio.get("sons", []) if x["id"] == id_audio), {})
    dossier = RACINE / "entrees" / (dossier_etape or etape) / "audio"
    livre = dossier.is_dir() and any(p.stem == id_audio and p.suffix.lower() in SONS for p in dossier.iterdir())
    integre = bool(d.get("fichier")) and (RACINE / d["fichier"]).exists()
    return {"id": f"{etape}.audio.{id_audio}", "qui": "toi", "texte": texte,
            "ou": f"entrees/{dossier_etape or etape}/audio/{id_audio}.wav",
            "etat": "integre" if integre else "livre" if livre else "a_faire"}


def calculer():
    plan = lire(PLAN)
    coches = lire(COCHES, {})
    d = RACINE / "data"
    sprites = lire(d / "sprites.json", {})
    audio = lire(d / "audio.json", {})
    textes = lire(d / "textes" / "fr.json", {})
    feedback = lire(d / "feedback.json", {})
    persos = {p["id"]: p for p in lire(d / "personnages.json", {}).get("personnages", [])}
    ennemis = lire(d / "ennemis.json", {}).get("ennemis", [])
    techs = {c["id"]: c for c in lire(d / "competences.json", {}).get("competences", [])}
    attaque = lire(d / "balance.json", {}).get("regles", {}).get("action_attaque", "")
    poses = {p["nom"]: p for p in sprites.get("poses", [])}
    directions = sprites.get("directions", [])
    gen = plan.get("generation", {})
    rangs = lire(d / "balance.json", {}).get("rangs_techs", [])
    def rangs_obtenus(quand):
        return [int(r["rang"]) for r in rangs if r["obtenu"] in quand]
    monde, equipe = 0, []  # mondes finis et persos recrutés, dans l'ordre de production du plan
    etapes = []
    for e in plan["etapes"]:
        ch = lire(d / "chapitres" / f"{e['id']}.json")
        sections = [{"type": "liste", **s} for s in e["sections"]]
        generees = []
        if ch:
            recrue = ch.get("recrue")
            if recrue in persos:
                n = nom(textes, persos[recrue], recrue.split(".")[1].replace("_", " ").title())
                generees.append(grille_sprites(e["id"], recrue, f"Sprites de {n} [≈ 16×32 px dans une case 32×48]", list(poses.values()), directions, sprites))
                generees.append(grille_portraits(e["id"], recrue, f"Portraits de {n} [96 px de haut]", sprites))
            # Techs progressives (balance.json, rangs_techs) : la recrue arrive avec tous les rangs déjà obtenus
            # et gagne celui de la fin de l'étape ; l'équipe déjà recrutée gagne seulement ce dernier.
            if ch.get("groupe") in ("prologue", "fixe", "libre"):
                if ch["groupe"] == "prologue":
                    debut, gain = rangs_obtenus({"debut_prologue"}), rangs_obtenus({"fin_prologue"})
                else:
                    monde += 1
                    debut = rangs_obtenus({"debut_prologue", "fin_prologue"} | {f"mondes_finis_{j}" for j in range(monde)})
                    gain = rangs_obtenus({f"mondes_finis_{monde}"})
                if recrue in persos and recrue not in equipe:
                    equipe.append(recrue)
                lignes = []
                for p in equipe:
                    n = nom(textes, persos[p], p.split(".")[1].replace("_", " ").title())
                    for rg in sorted(set(debut + gain)) if p == recrue else gain:
                        tech = next((c for c in techs.values() if c.get("persos") == [p] and c.get("categorie", "simple") == "simple"
                                     and int(c.get("rang", 0)) == rg and c.get("statut") != "a_concevoir"), None)
                        lignes.append({"id": f"{e['id']}.tech.{p}.{rg}", "qui": "toi", "etat": "integre" if tech else None,
                                       "texte": f"{n} : tech de rang {rg}" + (" (gagnée à la fin de l'étape)" if rg in gain else "")
                                       + (f" — « {nom(textes, tech, tech['id'])} »" if tech else ""),
                                       "ou": f"entrees/{e['id']}/techs.txt"})
                        lignes.append({"id": f"{e['id']}.fx.{p}.{rg}", "qui": "toi",
                                       "etat": "integre" if tech and tech.get("vfx") else None,
                                       "texte": f"{n}, rang {rg} : effet visuel. Celui par défaut (couleur du type, forme de la zone) ou un effet spécial à décrire.",
                                       "ou": f"entrees/{e['id']}/techs.txt (ligne « effet visuel : »)"})
                if lignes:
                    generees.append({"type": "liste", "titre": "Techs à définir dans cette étape", "taches": lignes})
            for x in ennemis:
                if x.get("chapitre") != ch["id"]:
                    continue
                boss = x["id"] == ch.get("boss")
                liste = [poses[p] | {"directions": False} for p in gen.get("poses_boss" if boss else "poses_ennemi", []) if p in poses]
                n = nom(textes, x, x["id"].split(".")[1].replace("_", " "))
                g = grille_sprites(e["id"], x["id"], ("Boss : " if boss else "Ennemi : ") + n, liste, [], sprites)
                for l in g["lignes"]:  # ennemis : dessinés de côté seulement
                    for c in l["cellules"]:
                        c["dir"] = "cote"
                        c["chemin"] = c["chemin"].replace("/01.png", "/cote/01.png")
                        dossier = RACINE / c["chemin"].rsplit("/", 1)[0]
                        if c["etat"] == "a_faire" and a_des(dossier, IMAGES):
                            c["etat"] = "livre"
                g["colonnes"] = ["cote"]
                generees.append(g)
            sons = []
            if ch.get("musique"):
                sons.append(tache_audio(e["id"], ch["musique"], audio, "Musique du lieu (thème du chapitre)"))
            if gen.get("communs_dans") == e["id"]:
                for m in feedback.get("regles", {}).get("musiques", {}).values():
                    sons.append(tache_audio(e["id"], m, audio, f"Musique commune : {m.split('.')[1]}", "commun"))
                for s in audio.get("sons", []):
                    sons.append(tache_audio(e["id"], s["id"], audio, f"Bruit : {s.get('evenement', s['id']).replace('_', ' ')}", "commun"))
            if sons:
                generees.append({"type": "liste", "titre": "Musiques et bruits (liste de data/audio.json)", "taches": sons})
        # Tout se coche à la main ; un fichier détecté (livre, integre) coche tout seul, sauf si décoché à la main.
        for s in sections + generees:
            if s["type"] == "liste":
                for t in s["taches"]:
                    ou = t.get("ou", "")
                    if t.get("etat") is None and ou.startswith("entrees/") and not any(c in ou for c in "<+ ("):
                        f = RACINE / ou  # un seul fichier attendu : déposé = coché
                        if f.parent.is_dir() and any(p.stem == f.stem for p in f.parent.iterdir()):
                            t["etat"] = "livre"
                    if coches.get(t["id"]) is False:
                        t["etat"] = "a_faire"
                    elif t.get("etat") in (None, "a_faire"):
                        t["etat"] = "fait" if coches.get(t["id"]) else "a_faire"
            else:
                for l in s["lignes"]:
                    for c in l["cellules"]:
                        c["id"] = f"{s['id']}.{l['pose']}.{c['dir'] or 'unique'}"
                        if coches.get(c["id"]) is False:
                            c["etat"] = "a_faire"
                        elif c["etat"] == "a_faire" and coches.get(c["id"]):
                            c["etat"] = "fait"
        # chaque liste calculée va après la section écrite à la main du même domaine
        apres = {"grille": "Graphismes", "Musiques": "Audio", "Techs": "Données"}
        ranges = []
        for s in sections:
            ranges.append(s)
            ranges += [g for g in generees if apres.get(g["type"] if g["type"] == "grille" else g["titre"].split()[0]) == s["titre"]]
        ranges += [g for g in generees if g not in ranges]
        etapes.append({k: e[k] for k in ("id", "titre", "resume")} | {"sections": ranges})
    return {"etapes": etapes, "reference": {"poses": list(poses.values()), "directions": directions,
                                            "emotions": sprites.get("emotions", [])}}


class Page(BaseHTTPRequestHandler):
    def log_message(self, *_):
        pass

    def _envoyer(self, code, corps, type_="application/json; charset=utf-8"):
        b = corps.encode("utf-8") if isinstance(corps, str) else corps
        self.send_response(code)
        self.send_header("Content-Type", type_)
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(b)

    def do_GET(self):
        if self.path in ("/", "/index.html"):
            self._envoyer(200, (ICI / "index.html").read_bytes(), "text/html; charset=utf-8")
        elif self.path == "/api/suivi":
            self._envoyer(200, json.dumps(calculer(), ensure_ascii=False))
        elif self.path == "/api/consigne":
            self._envoyer(200, (RACINE / "prompts" / "nouveau_chapitre.md").read_text(encoding="utf-8"), "text/plain; charset=utf-8")
        else:
            self._envoyer(404, "{}")

    def do_POST(self):
        if self.path != "/api/coche":
            return self._envoyer(404, "{}")
        q = json.loads(self.rfile.read(int(self.headers.get("Content-Length", 0))) or b"{}")
        with VERROU:
            coches = lire(COCHES, {})
            coches[q["id"]] = bool(q.get("fait"))  # False = décoché à la main, même si un fichier est détecté
            COCHES.write_text(json.dumps(dict(sorted(coches.items())), ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        self._envoyer(200, "{}")


VERROU = threading.Lock()

if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    if "--verifier" in sys.argv:
        r = calculer()
        ids = [t["id"] for e in r["etapes"] for s in e["sections"] if s["type"] == "liste" for t in s["taches"]]
        doubles = {i for i in ids if ids.count(i) > 1}
        if doubles:
            sys.exit(f"suivi/plan.json : IDs en double : {', '.join(sorted(doubles))}")
        print(f"Suivi : {len(r['etapes'])} étapes, {len(ids)} tâches en liste.")
        sys.exit(0)
    url = f"http://127.0.0.1:{PORT}/"
    try:
        serveur = ThreadingHTTPServer(("127.0.0.1", PORT), Page)
    except OSError:  # déjà lancé : on ouvre juste la page
        webbrowser.open(url)
        sys.exit(0)
    print(f"Fiche de suivi : {url}\nLaisse cette fenêtre ouverte. Ferme-la pour arrêter.")
    webbrowser.open(url)
    serveur.serve_forever()
