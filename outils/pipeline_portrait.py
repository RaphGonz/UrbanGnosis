#!/usr/bin/env python3
"""Pipeline portrait : une image par émotion → portraits/<nom>/ et data/sprites.json ("portraits").

Source : un dossier avec <emotion>.png (émotions : data/sprites.json, "emotions").
    brut/portraits/red/neutre.png joie.png colere.png …
Usage :
    python outils/pipeline_portrait.py brut/portraits/red perso.red [--hauteur 96]
--hauteur : réduit chaque image à cette hauteur en pixels (sans lissage). Sans : taille gardée.
Dépendance : pip install pillow
"""
import argparse, json, sys
from pathlib import Path

try:
    from PIL import Image
except ImportError:
    sys.exit("Installer Pillow : pip install pillow")

RACINE = Path(__file__).resolve().parent.parent


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("source")
    ap.add_argument("pour", help="perso.*, pnj.* ou ennemi.*")
    ap.add_argument("--hauteur", type=int)
    a = ap.parse_args()
    chemin = RACINE / "data" / "sprites.json"
    d = json.loads(chemin.read_text(encoding="utf-8"))
    nom = a.pour.split(".", 1)[1]
    dossier = RACINE / "portraits" / nom
    dossier.mkdir(parents=True, exist_ok=True)
    emotions = {}
    for p in sorted(Path(a.source).iterdir()):
        if p.suffix.lower() not in (".png", ".jpg", ".webp"):
            continue
        if p.stem not in d["emotions"]:
            print(f"Ignoré : {p.name} (émotion inconnue ; possibles : {', '.join(d['emotions'])})")
            continue
        img = Image.open(p).convert("RGBA")
        if a.hauteur and img.height != a.hauteur:
            img = img.resize((max(1, round(img.width * a.hauteur / img.height)), a.hauteur), Image.NEAREST)
        img.save(dossier / f"{p.stem}.png")
        emotions[p.stem] = f"portraits/{nom}/{p.stem}.png"
    if not emotions:
        sys.exit(f"Aucune émotion trouvée dans {a.source}")
    d["portraits"] = [x for x in d["portraits"] if x["pour"] != a.pour] + [{"pour": a.pour, "emotions": emotions}]
    chemin.write_text(json.dumps(d, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    manque = [e for e in d["emotions"] if e not in emotions]
    print(f"portraits/{nom}/ : {len(emotions)} émotion(s)" + (f" ; manquent : {', '.join(manque)}" if manque else ""))


if __name__ == "__main__":
    main()
