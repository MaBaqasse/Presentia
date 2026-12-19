"""Segmentation de la vidéo de classe (Personne 3).

Entrée : un fichier vidéo et le nombre d'images voulu (3 ou 4).
Sortie : une liste de dictionnaires, une par image gardée :
    {"image": tableau BGR uint8, "instant_s": secondes, "nettete": nombre}

La vidéo est découpée en tranches de durée égale ; dans chaque tranche on
garde l'image la plus nette (variance du Laplacien). Une tranche dont la
meilleure image est floue est rejetée.

Test en ligne de commande, depuis backend/ :
    python extraction_images.py ma_video.mp4 --nb 4 --sortie images_extraites
"""
import argparse
from pathlib import Path

import cv2

DUREE_MIN = 1.0       # secondes
DUREE_MAX = 16.0      # CONTRAT_IA : 15 s au plus (1 s de tolérance)
SEUIL_NETTETE = 60.0  # à régler en semaine 3 sur les vidéos de test
CANDIDATES = 8        # images examinées par tranche
LARGEUR_MESURE = 640  # la netteté se mesure toujours à la même taille


class ErreurVideo(Exception):
    """Vidéo illisible, trop courte, trop longue ou trop floue."""


def nettete(image) -> float:
    hauteur, largeur = image.shape[:2]
    if largeur > LARGEUR_MESURE:
        image = cv2.resize(
            image, (LARGEUR_MESURE, int(hauteur * LARGEUR_MESURE / largeur))
        )
    gris = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
    return float(cv2.Laplacian(gris, cv2.CV_64F).var())


def extraire_images(chemin_video, nb_images: int = 4,
                    seuil: float = SEUIL_NETTETE) -> list[dict]:
    if nb_images not in (3, 4):
        raise ValueError("nb_images doit valoir 3 ou 4")

    video = cv2.VideoCapture(str(chemin_video))
    if not video.isOpened():
        raise ErreurVideo("Impossible d'ouvrir la vidéo.")
    try:
        total = int(video.get(cv2.CAP_PROP_FRAME_COUNT))
        cadence = video.get(cv2.CAP_PROP_FPS)
        if total <= 0 or cadence <= 0:
            raise ErreurVideo("Vidéo illisible : durée inconnue.")
        duree = total / cadence
        if duree < DUREE_MIN:
            raise ErreurVideo(f"Vidéo trop courte ({duree:.1f} s).")
        if duree > DUREE_MAX:
            raise ErreurVideo(f"Vidéo trop longue ({duree:.1f} s).")

        gardees = []
        taille = total / nb_images
        for i in range(nb_images):
            debut = int(i * taille)
            fin = max(debut + 1, int((i + 1) * taille))
            meilleure = None
            for k in range(CANDIDATES):
                numero = debut + int((fin - debut) * (k + 0.5) / CANDIDATES)
                video.set(cv2.CAP_PROP_POS_FRAMES, numero)
                lu, image = video.read()
                if not lu:
                    continue
                score = nettete(image)
                if meilleure is None or score > meilleure["nettete"]:
                    meilleure = {
                        "image": image,
                        "instant_s": round(numero / cadence, 2),
                        "nettete": round(score, 1),
                    }
            if meilleure is not None and meilleure["nettete"] >= seuil:
                gardees.append(meilleure)

        if not gardees:
            raise ErreurVideo("Aucune image assez nette dans la vidéo.")
        return gardees
    finally:
        video.release()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("video")
    parser.add_argument("--nb", type=int, default=4)
    parser.add_argument("--sortie", default="images_extraites")
    args = parser.parse_args()

    dossier = Path(args.sortie)
    dossier.mkdir(exist_ok=True)
    for n, r in enumerate(extraire_images(args.video, args.nb), start=1):
        fichier = dossier / f"image{n}_{r['instant_s']}s.jpg"
        cv2.imwrite(str(fichier), r["image"])
        print(f"{fichier.name} : instant {r['instant_s']} s, netteté {r['nettete']}")