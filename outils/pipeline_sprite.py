#!/usr/bin/env python3
"""Pipeline sprite : images brutes → réduction → palette fixe → grille → planche → data/sprites.json.

Source : un dossier par animation, images dans l'ordre alphabétique.
    brut/red/repos/01.png 02.png …
    brut/red/marche/01.png …
Animations possibles : repos, marche, attaque, tech, degats, ko, victoire.

Usage :
    python outils/pipeline_sprite.py brut/red perso.red --taille 32x48 [--palette palette.png] [--ips 8]
    python outils/pipeline_sprite.py brut/coffre marqueur.coffre --taille 16

Résultat : sprites/<nom>.png (une ligne par animation) et l'entrée sprite.<nom> dans data/sprites.json.
--palette : une image dont les couleurs forment la palette fixe (ex. une bande de pixels), ou une liste
"#rrggbb,#rrggbb,...". Sans palette, les couleurs sont gardées.
Dépendance : pip install pillow
"""
import argparse, json, sys
from pathlib import Path

try:
    from PIL import Image
except ImportError:
    sys.exit("Installer Pillow : pip install pillow")

RACINE = Path(__file__).resolve().parent.parent
ANIMATIONS = ["repos", "marche", "attaque", "tech", "degats", "ko", "victoire"]
BOUCLE = {"repos": True, "marche": True, "victoire": True}


def palette(arg):
    if not arg:
        return None
    if Path(arg).exists():
        couleurs = sorted({c[:3] for c in Image.open(arg).convert("RGBA").getdata() if c[3] > 0})
    else:
        couleurs = [tuple(int(h.strip().lstrip("#")[i:i + 2], 16) for i in (0, 2, 4)) for h in arg.split(",")]
    return couleurs


def vers_palette(img, couleurs):
    """Chaque pixel opaque prend la couleur la plus proche de la palette ; la transparence est gardée."""
    if not couleurs:
        return img
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a < 128:
                px[x, y] = (0, 0, 0, 0)
                continue
            c = min(couleurs, key=lambda p: (p[0] - r) ** 2 + (p[1] - g) ** 2 + (p[2] - b) ** 2)
            px[x, y] = (*c, 255)
    return img


def dimensions(texte):
    """'32' → (32, 32) ; '32x48' → (32, 48)."""
    l, _, h = texte.lower().partition("x")
    return int(l), int(h or l)


def reduire(img, l, h):
    """Recadre sur le contenu, garde les proportions, réduit sans lissage, centre en bas de la case."""
    img = img.convert("RGBA")
    boite = img.getbbox() or (0, 0, img.width, img.height)
    img = img.crop(boite)
    echelle = min(l / img.width, h / img.height, 1.0)
    if echelle < 1.0:
        img = img.resize((max(1, round(img.width * echelle)), max(1, round(img.height * echelle))), Image.NEAREST)
    case = Image.new("RGBA", (l, h), (0, 0, 0, 0))
    case.paste(img, ((l - img.width) // 2, h - img.height), img)
    return case


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("source")
    ap.add_argument("pour", help="perso.*, ennemi.*, archetype.*, pnj.* ou marqueur.*")
    ap.add_argument("--taille", type=dimensions, required=True,
                    help="case en pixels : 32x48 (perso, échelle Chrono Trigger), 32, 16…")
    ap.add_argument("--palette")
    ap.add_argument("--ips", type=float, default=8, help="images par seconde")
    a = ap.parse_args()
    l, h = a.taille

    source = Path(a.source)
    couleurs = palette(a.palette)
    lignes = []
    for nom in ANIMATIONS:
        dossier = source / nom
        if dossier.is_dir():
            images = sorted(p for p in dossier.iterdir() if p.suffix.lower() in (".png", ".gif", ".jpg", ".webp"))
            if images:
                lignes.append((nom, [vers_palette(reduire(Image.open(p), l, h), couleurs) for p in images]))
    if not lignes:
        sys.exit(f"Aucune animation trouvée dans {source} (dossiers attendus : {', '.join(ANIMATIONS)})")

    largeur = max(len(imgs) for _, imgs in lignes)
    planche = Image.new("RGBA", (largeur * l, len(lignes) * h), (0, 0, 0, 0))
    for y, (_, imgs) in enumerate(lignes):
        for x, img in enumerate(imgs):
            planche.paste(img, (x * l, y * h))
    nom = a.pour.split(".", 1)[1]
    sortie = RACINE / "sprites" / f"{nom}.png"
    sortie.parent.mkdir(exist_ok=True)
    planche.save(sortie)

    chemin = RACINE / "data" / "sprites.json"
    d = json.loads(chemin.read_text(encoding="utf-8"))
    entree = {"id": f"sprite.{nom}", "pour": a.pour, "fichier": f"sprites/{nom}.png",
              "case": {"largeur": l, "hauteur": h},
              "animations": [{"nom": n, "ligne": i, "images": len(imgs), "ips": a.ips, "boucle": BOUCLE.get(n, False)}
                             for i, (n, imgs) in enumerate(lignes)]}
    d["sprites"] = [s for s in d["sprites"] if s["id"] != entree["id"]] + [entree]
    chemin.write_text(json.dumps(d, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"{sortie.relative_to(RACINE)} : {len(lignes)} animation(s) ; data/sprites.json mis à jour ({entree['id']}).")


if __name__ == "__main__":
    main()
