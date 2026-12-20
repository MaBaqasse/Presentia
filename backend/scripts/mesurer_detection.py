"""Mesure la détection des visages sur des images de classe, pour plusieurs réglages.

    python scripts/mesurer_detection.py --dossier donnees_test/classes
    python scripts/mesurer_detection.py --dossier donnees_test/classes --sombre 0.35

Le nombre de visages attendus se lit dans le nom du fichier (classe_12.jpg : 12 visages)
ou dans un CSV (--attendus attendus.csv, colonnes : fichier,attendus).
--sombre 0.35 simule une lumière faible (l'image est assombrie). Le profil demande de vraies photos.
Aucune reconnaissance ici : seulement « combien de visages sont trouvés ? ».
"""

import argparse
import csv
import glob
import os
import re
import sys
import time

import cv2
import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import visage_service as vs  # noqa: E402

SCORES = (0.8, 0.7, 0.6, 0.5)
DECOUPES = (None, (2, 2), (3, 2))


def attendus(chemin, table):
    nom = os.path.basename(chemin)
    if nom in table:
        return table[nom]
    m = re.search(r"_(\d+)\.\w+$", nom)
    return int(m.group(1)) if m else None


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--dossier", required=True)
    p.add_argument("--attendus")
    p.add_argument("--sombre", type=float, help="facteur d'assombrissement (ex. 0.35)")
    a = p.parse_args()

    table = {}
    if a.attendus:
        with open(a.attendus, encoding="utf-8") as f:
            table = {l["fichier"]: int(l["attendus"]) for l in csv.DictReader(f)}

    images = []
    for motif in ("*.jpg", "*.jpeg", "*.png"):
        for chemin in sorted(glob.glob(os.path.join(a.dossier, motif))):
            n = attendus(chemin, table)
            image = cv2.imread(chemin, cv2.IMREAD_COLOR)
            if image is None or n is None:
                continue
            if a.sombre:
                image = np.clip(image.astype(np.float32) * a.sombre, 0, 255).astype(np.uint8)
            reduite, _ = vs._reduire(image, vs.TAILLE_MAX_CLASSE)
            images.append((os.path.basename(chemin), reduite, n))
    if not images:
        print("Aucune image avec un nombre de visages attendu (nom classe_12.jpg ou --attendus).")
        return 1

    total = sum(n for _, _, n in images)
    print(f"\n{len(images)} images, {total} visages attendus" + (f", assombries x{a.sombre}" if a.sombre else "") + "\n")
    print(f"{'score':>6s} {'découpe':>8s} {'trouvés/attendus':>18s} {'taux':>6s} {'en trop':>8s} {'ms/image':>9s}")
    for score in SCORES:
        for decoupe in DECOUPES:
            trouves = en_trop = 0
            debut = time.perf_counter()
            for _, image, n in images:
                k = len(vs._detecter_classe(image, score, decoupe or ()))
                trouves += min(k, n)
                en_trop += max(0, k - n)
            ms = 1000 * (time.perf_counter() - debut) / len(images)
            nom = "aucune" if decoupe is None else f"{decoupe[0]}x{decoupe[1]}"
            print(f"{score:6.2f} {nom:>8s} {trouves:>10d}/{total:<7d} {100 * trouves / total:5.0f}% {en_trop:8d} {ms:9.0f}")
    return 0


if __name__ == "__main__":
    sys.exit(main())