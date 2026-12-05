#!/usr/bin/env python3
"""Pipeline musique : coupe en boucle, règle le volume, convertit en OGG, met à jour data/audio.json.

Usage :
    python outils/pipeline_musique.py brut/centrale.mp3 musique.ch1_centrale --debut 2.5 --fin 94.0
    python outils/pipeline_musique.py brut/tic.wav son.menu_curseur

--debut / --fin : bornes de la boucle en secondes (par défaut : tout le fichier).
--lufs : volume cible (défaut -16 pour la musique, -14 pour les sons).
Résultat : audio/musiques/<nom>.ogg ou audio/sons/<nom>.ogg, et le champ "fichier" de l'entrée dans data/audio.json.
Dépendance : ffmpeg dans le PATH.
"""
import argparse, json, shutil, subprocess, sys
from pathlib import Path

RACINE = Path(__file__).resolve().parent.parent


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("source")
    ap.add_argument("id", help="musique.* ou son.* (déjà présent dans data/audio.json)")
    ap.add_argument("--debut", type=float)
    ap.add_argument("--fin", type=float)
    ap.add_argument("--lufs", type=float)
    a = ap.parse_args()
    if not shutil.which("ffmpeg"):
        sys.exit("ffmpeg introuvable dans le PATH.")

    musique = a.id.startswith("musique.")
    if not (musique or a.id.startswith("son.")):
        sys.exit("L'ID doit commencer par musique. ou son.")
    chemin_audio = RACINE / "data" / "audio.json"
    d = json.loads(chemin_audio.read_text(encoding="utf-8"))
    liste = d["musiques" if musique else "sons"]
    entree = next((e for e in liste if e["id"] == a.id), None)
    if entree is None:
        sys.exit(f"{a.id} n'est pas dans data/audio.json : ajoute d'abord l'entrée.")

    nom = a.id.split(".", 1)[1]
    relatif = f"audio/{'musiques' if musique else 'sons'}/{nom}.ogg"
    sortie = RACINE / relatif
    sortie.parent.mkdir(parents=True, exist_ok=True)
    lufs = a.lufs if a.lufs is not None else (-16 if musique else -14)
    cmd = ["ffmpeg", "-y", "-loglevel", "error"]
    if a.debut is not None:
        cmd += ["-ss", str(a.debut)]
    if a.fin is not None:
        cmd += ["-to", str(a.fin)]
    cmd += ["-i", a.source, "-af", f"loudnorm=I={lufs}:TP=-1.5:LRA=11", "-ar", "44100",
            "-c:a", "libvorbis", "-q:a", "6", str(sortie)]
    subprocess.run(cmd, check=True)

    entree["fichier"] = relatif
    entree["statut"] = "a_valider"
    chemin_audio.write_text(json.dumps(d, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"{relatif} écrit ; {a.id} mis à jour dans data/audio.json.")


if __name__ == "__main__":
    main()
