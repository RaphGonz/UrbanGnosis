#!/usr/bin/env python3
"""Valide tout le dossier data/ : schémas JSON + références croisées.

Usage : python3 outils/valider_donnees.py [dossier_du_projet]
Code de sortie : 0 si tout est valide, 1 sinon.
Dépendance : pip install jsonschema
"""
import json, re, sys
from pathlib import Path

sys.stdout.reconfigure(encoding="utf-8")  # console Windows (cp1252)

try:
    from jsonschema import Draft202012Validator
except ImportError:
    sys.exit("Installer jsonschema : pip install jsonschema")

RACINE = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent)
DATA, SCHEMAS = RACINE / "data", RACINE / "schemas"
PREFIXES = ["perso", "element", "statut", "competence", "objet", "ennemi", "archetype",
            "groupe", "chapitre", "passif", "fin", "stat", "scene", "pnj", "musique", "son", "sprite"]
RE_REF = re.compile(r"^(%s)\.[a-z0-9_]+$" % "|".join(PREFIXES))
RE_TEXTE = re.compile(r"^texte\.[a-z0-9_.]+$")

erreurs, alertes = [], []

def schema_pour(chemin: Path) -> Path:
    rel = chemin.relative_to(DATA)
    if rel.parts[0] == "chapitres": return SCHEMAS / "chapitre.schema.json"
    if rel.parts[0] == "dialogues": return SCHEMAS / "dialogue.schema.json"
    if rel.parts[0] == "textes":    return SCHEMAS / "textes.schema.json"
    return SCHEMAS / f"{chemin.stem}.schema.json"

def parcourir(obj, chemin=""):
    """Donne (chemin, clé, valeur) pour chaque valeur texte."""
    if isinstance(obj, dict):
        for k, v in obj.items():
            yield from parcourir(v, f"{chemin}.{k}" if chemin else k)
            if isinstance(v, str): yield chemin, k, v
    elif isinstance(obj, list):
        for i, v in enumerate(obj):
            if isinstance(v, str): yield chemin, str(i), v
            else: yield from parcourir(v, f"{chemin}[{i}]")

fichiers = {}
for f in sorted(DATA.rglob("*.json")):
    nom = f.relative_to(RACINE).as_posix()
    try:
        fichiers[nom] = json.loads(f.read_text(encoding="utf-8"))
    except json.JSONDecodeError as e:
        erreurs.append(f"{nom} : JSON illisible, ligne {e.lineno} : {e.msg}")
        continue
    sch = schema_pour(f)
    if not sch.exists():
        erreurs.append(f"{nom} : aucun schéma ({sch.name})")
        continue
    v = Draft202012Validator(json.loads(sch.read_text(encoding="utf-8")))
    for e in sorted(v.iter_errors(fichiers[nom]), key=lambda e: list(e.path)):
        lieu = "/".join(str(p) for p in e.path) or "(racine)"
        erreurs.append(f"{nom} : {lieu} : {e.message}")

# --- IDs définis
ids = {}
for nom, d in fichiers.items():
    for chemin, cle, val in parcourir(d):
        if cle == "id" and RE_REF.match(val):
            if val in ids:
                erreurs.append(f"{nom} : ID en double '{val}' (déjà dans {ids[val]})")
            ids[val] = nom
for nom, d in fichiers.items():  # un chapitre = un fichier ; son id est à la racine
    if isinstance(d, dict) and isinstance(d.get("id"), str) and d["id"] not in ids:
        ids[d["id"]] = nom
textes = fichiers.get("data/textes/fr.json", {})

# --- Références
textes_utilises = set()
cartes = {}  # chemin de carte -> chapitre qui la cite
for nom, d in fichiers.items():
    if nom.startswith("data/textes/"): continue
    for chemin, cle, val in parcourir(d):
        if cle == "id": continue
        if RE_REF.match(val) and val not in ids:
            erreurs.append(f"{nom} : {chemin}.{cle} : référence inconnue '{val}'")
        if RE_TEXTE.match(val):
            textes_utilises.add(val)
            if val not in textes:
                erreurs.append(f"{nom} : {chemin}.{cle} : texte manquant '{val}' dans textes/fr.json")
        if cle == "dialogues" and val.startswith("dialogues/") and not (DATA / val).exists():
            erreurs.append(f"{nom} : {chemin} : fichier absent data/{val}")
        if cle == "carte":
            if (RACINE / val).exists(): cartes[val] = nom
            else: alertes.append(f"carte pas encore écrite : {val}")

# --- Cartes Godot (cartes/<chapitre>.tscn) : racine Carte + marqueurs instanciés
MARQUEURS = "res://src/presentation/carte/marqueurs/"
CIBLE_REQUISE = {"combat", "coffre", "porte", "pnj", "dialogue", "activable", "embranchement", "perso"}
PREFIXE_CIBLE = {"pnj": "pnj.", "dialogue": "scene.", "recrue": "scene.", "perso": "perso."}
HORS_HUB = {"combat", "boss", "recrue", "cable", "embranchement", "distributeur"}
CARTE_HUB = "cartes/hub.tscn"
RE_ENTETE = re.compile(r'^\[(ext_resource|node) (.*)\]$')
RE_ATTR = re.compile(r'(\w+)="([^"]*)"')
RE_INSTANCE = re.compile(r'instance=ExtResource\("([^"]+)"\)')

def lire_tscn(chemin):
    """Donne la liste des nœuds : {nom, instance (chemin res://), props}."""
    ext, noeuds, courant = {}, [], None
    for ligne in chemin.read_text(encoding="utf-8").splitlines():
        m = RE_ENTETE.match(ligne)
        if m:
            attrs = dict(RE_ATTR.findall(m.group(2)))
            courant = None
            if m.group(1) == "ext_resource":
                ext[attrs.get("id")] = attrs.get("path")
            else:
                inst = RE_INSTANCE.search(m.group(2))
                courant = {"nom": attrs["name"], "instance": ext.get(inst.group(1)) if inst else None, "props": {}}
                noeuds.append(courant)
        elif courant is not None and " = " in ligne:
            cle, val = ligne.split(" = ", 1)
            try: courant["props"][cle] = json.loads(val)
            except json.JSONDecodeError: courant["props"][cle] = val
    return noeuds

def verifier_carte(chemin, nom_chapitre):
    """nom_chapitre = None pour le hub."""
    noeuds = lire_tscn(RACINE / chemin)
    chapitre = fichiers[nom_chapitre] if nom_chapitre else {"id": "", "groupes": []}
    if not noeuds or noeuds[0]["props"].get("chapitre", "") != chapitre["id"]:
        erreurs.append(f"{chemin} : la racine doit être une Carte avec chapitre = \"{chapitre['id']}\"")
    marqueurs = []
    for n in noeuds:
        if not (n["instance"] or "").startswith(MARQUEURS): continue
        fichier_type = RACINE / n["instance"][len("res://"):]
        if not fichier_type.exists():
            erreurs.append(f"{chemin} : {n['nom']} : marqueur inconnu {n['instance']}"); continue
        defaut = lire_tscn(fichier_type)[0]["props"]
        marqueurs.append({"nom": n["nom"], **defaut, **n["props"]})
    portes = {m["nom"] for m in marqueurs if m.get("type") == "porte"}
    groupes_places = set()
    for m in marqueurs:
        t, cible, lieu = m.get("type"), str(m.get("cible", "")), f"{chemin} : {m['nom']}"
        if t in CIBLE_REQUISE and not cible:
            erreurs.append(f"{lieu} : {t} sans cible"); continue
        if t == "porte" and cible not in portes:
            erreurs.append(f"{lieu} : porte vers une porte inconnue '{cible}'")
        elif t == "coffre" and cible != "billets" and not cible.startswith("objet."):
            erreurs.append(f"{lieu} : coffre : cible objet.* ou billets, pas '{cible}'")
        elif t in PREFIXE_CIBLE and cible and not cible.startswith(PREFIXE_CIBLE[t]):
            erreurs.append(f"{lieu} : {t} : cible {PREFIXE_CIBLE[t]}* attendue, pas '{cible}'")
        if not nom_chapitre and t in HORS_HUB:
            erreurs.append(f"{lieu} : un marqueur {t} n'a pas sa place au hub")
        elif t == "combat":
            groupes_places.add(cible)
            if cible not in chapitre.get("groupes", []):
                erreurs.append(f"{lieu} : le groupe '{cible}' n'est pas dans les groupes de {nom_chapitre}")
        if RE_REF.match(cible) and cible not in ids:
            erreurs.append(f"{lieu} : référence inconnue '{cible}'")
    departs = sum(m.get("type") == "depart" for m in marqueurs)
    if departs != 1: erreurs.append(f"{chemin} : {departs} marqueur(s) depart, il en faut 1")
    for g in sorted(set(chapitre.get("groupes", [])) - groupes_places):
        alertes.append(f"{chemin} : groupe jamais placé : {g}")

for chemin, nom in cartes.items():
    verifier_carte(chemin, nom)
if (RACINE / CARTE_HUB).exists():
    verifier_carte(CARTE_HUB, None)
else:
    alertes.append(f"carte du hub pas encore faite : {CARTE_HUB}")

# --- Règles métier simples
persos = {p["id"]: p for p in fichiers.get("data/personnages.json", {}).get("personnages", [])}
for nom, d in fichiers.items():
    if nom.startswith("data/chapitres/") and d.get("secret"):
        s = d["secret"]
        if s["perso"] != d.get("recrue") and d["id"] != "chapitre.finale":
            erreurs.append(f"{nom} : le secret porte sur {s['perso']} mais la recrue est {d.get('recrue')}")
        attendu = persos.get(s["perso"], {}).get("passif_sain", {}).get("id")
        if s["si_reussi"]["passif"] != attendu:
            erreurs.append(f"{nom} : le passif du secret ne correspond pas à passif_sain de {s['perso']}")

# --- Poses et portraits (data/sprites.json)
sp = fichiers.get("data/sprites.json", {})
poses = {p["nom"]: p for p in sp.get("poses", [])}
emotions = set(sp.get("emotions", []))
def pose_connue(n):
    return n in poses or any(n == f"{p}_{d}" for p in poses if poses[p]["directions"] for d in sp.get("directions", []))
for s in sp.get("sprites", []):
    for a in s["animations"]:
        if not pose_connue(a["nom"]):
            erreurs.append(f"data/sprites.json : {s['id']} : pose inconnue '{a['nom']}'")
    if s.get("fichier") and not (RACINE / s["fichier"]).exists():
        erreurs.append(f"data/sprites.json : {s['id']} : fichier absent {s['fichier']}")
for p in sp.get("portraits", []):
    for e, f in p["emotions"].items():
        if e not in emotions: erreurs.append(f"data/sprites.json : portrait {p['pour']} : émotion inconnue '{e}'")
        if not (RACINE / f).exists(): erreurs.append(f"data/sprites.json : portrait {p['pour']} : fichier absent {f}")
for n in fichiers.get("data/feedback.json", {}).get("regles", {}).get("poses", {}).values():
    if n not in poses: erreurs.append(f"data/feedback.json : regles.poses : pose inconnue '{n}'")
for c in fichiers.get("data/competences.json", {}).get("competences", []):
    if c.get("pose") and c["pose"] not in poses:
        erreurs.append(f"data/competences.json : {c['id']} : pose inconnue '{c['pose']}'")
for sc in fichiers.get("data/scenes.json", {}).get("scenes", []):
    for i, l in enumerate(sc["lignes"]):
        if l.get("emotion") and l["emotion"] not in emotions:
            erreurs.append(f"data/scenes.json : {sc['id']} ligne {i + 1} : émotion inconnue '{l['emotion']}'")
        if l.get("pose") and l["pose"] not in poses:
            erreurs.append(f"data/scenes.json : {sc['id']} ligne {i + 1} : pose inconnue '{l['pose']}'")

for t in sorted(set(textes) - textes_utilises - {k for k in textes if k.startswith("texte.ui.")}):
    alertes.append(f"texte jamais utilisé : {t}")

nb = {k: 0 for k in ("a_valider", "a_concevoir", "a_regler")}
for d in fichiers.values():
    for _, cle, val in parcourir(d):
        if val in nb: nb[val] += 1

print(f"Fichiers : {len(fichiers)} | IDs : {len(ids)} | textes : {len(textes)}")
print(f"Contenu marqué : {nb['a_valider']} à valider, {nb['a_concevoir']} à concevoir, {nb['a_regler']} à régler")
for a in sorted(set(alertes)): print(f"  alerte : {a}")
if erreurs:
    print(f"\n{len(erreurs)} ERREUR(S) :")
    for e in erreurs: print(f"  ✗ {e}")
    sys.exit(1)
print("\n✓ Données valides.")
