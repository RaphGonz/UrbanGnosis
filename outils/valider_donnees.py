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
            "groupe", "chapitre", "passif", "fin", "stat"]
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
        if cle == "carte" and not (RACINE / val).exists():
            alertes.append(f"carte pas encore écrite : {val}")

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

for t in sorted(set(textes) - textes_utilises):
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
