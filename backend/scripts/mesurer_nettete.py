"""Mesure la netteté de photos d'inscription pour choisir SEUIL_NETTETE.

    python scripts/mesurer_nettete.py --n 100              # 100 photos de LFW (images complètes 250x250)
    python scripts/mesurer_nettete.py --dossier mes_photos # ou vos propres photos (jpg, png)

Pour chaque photo, le script mesure la netteté du visage (variance du Laplacien du visage en 128x128),
puis refait la mesure sur deux versions floutées de la même photo. Il affiche ensuite :

* la répartition de la netteté des photos normales et des photos floutées ;
* pour plusieurs seuils possibles, la part de photos normales refusées à tort et la part de
  photos floutées qui passeraient quand même ;
* une suggestion de seuil.

Les mesures sont aussi enregistrées dans nettete_mesures.csv.
Les modèles YuNet et SFace doivent être téléchargés (scripts/telecharger_modeles.py).
"""

import argparse
import csv
import glob
import os
import sys

import cv2
import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import visage_service as vs  # noqa: E402

SIGMAS_FLOU = (1.5, 3.0)           # force du flou gaussien appliqué aux versions "floues"
SEUILS_A_TESTER = (30, 40, 50, 60, 80, 100, 120, 150)


# ---------- Chargement des images : listes de (nom, octets) ----------


def png(image_bgr) -> bytes:
    ok, tampon = cv2.imencode(".png", image_bgr)
    if not ok:
        raise RuntimeError("encodage PNG impossible")
    return tampon.tobytes()


def images_lfw(n: int, graine: int):
    from sklearn.datasets import fetch_lfw_people  # téléchargé à la première utilisation

    lfw = fetch_lfw_people(min_faces_per_person=2, color=True, slice_=None, resize=1.0)
    generateur = np.random.default_rng(graine)
    indices = generateur.choice(len(lfw.images), size=min(n, len(lfw.images)), replace=False)
    # scikit-learn renvoie du RGB en décimaux entre 0 et 1 : bgr_uint8 convertit pour OpenCV.
    return [(f"lfw_{int(i)}", vs.bgr_uint8(lfw.images[i])) for i in indices]


def images_dossier(dossier: str, n: int):
    chemins = sorted(
        c for motif in ("*.jpg", "*.jpeg", "*.png", "*.JPG", "*.JPEG", "*.PNG")
        for c in glob.glob(os.path.join(dossier, motif))
    )[:n]
    resultat = []
    for chemin in chemins:
        image = cv2.imread(chemin, cv2.IMREAD_COLOR)
        if image is not None:
            resultat.append((os.path.basename(chemin), image))
    return resultat


# ---------- Mesures ----------


def mesurer(images):
    """Une ligne par (image, variante). Variantes : "normale", "flou_1.5", "flou_3.0"."""
    lignes = []
    for nom, image in images:
        variantes = [("normale", image)]
        for sigma in SIGMAS_FLOU:
            variantes.append((f"flou_{sigma}", cv2.GaussianBlur(image, (0, 0), sigma)))
        for variante, contenu in variantes:
            m = vs.mesurer_photo(png(contenu))
            lignes.append({"image": nom, "variante": variante, **m})
    return lignes


def valeurs(lignes, variante):
    """Netteté des photos de cette variante où l'on a trouvé exactement un visage."""
    return np.array(
        [l["nettete"] for l in lignes
         if l["variante"] == variante and l["nb_visages"] == 1 and l["nettete"] is not None],
        dtype=float,
    )


def afficher(lignes):
    variantes = sorted({l["variante"] for l in lignes}, key=lambda v: (v != "normale", v))
    total = len({l["image"] for l in lignes})
    print(f"\n{total} photos mesurées.\n")

    print("Verdicts avec les réglages actuels (SEUIL_NETTETE = %s) :" % vs.SEUIL_NETTETE)
    for variante in variantes:
        sous = [l for l in lignes if l["variante"] == variante]
        comptes = {}
        for l in sous:
            comptes[l["verdict"] or "acceptee"] = comptes.get(l["verdict"] or "acceptee", 0) + 1
        detail = ", ".join(f"{k} : {v}" for k, v in sorted(comptes.items()))
        print(f"  {variante:10s} {detail}")

    print("\nRépartition de la netteté (photos avec exactement un visage) :")
    print(f"  {'variante':10s} {'n':>4s} {'min':>7s} {'5 %':>7s} {'25 %':>7s} {'médiane':>8s} {'75 %':>7s} {'95 %':>7s} {'max':>8s}")
    for variante in variantes:
        v = valeurs(lignes, variante)
        if len(v) == 0:
            print(f"  {variante:10s} {0:4d}   (aucune photo mesurable)")
            continue
        p = np.percentile(v, [0, 5, 25, 50, 75, 95, 100])
        print(f"  {variante:10s} {len(v):4d} " + " ".join(f"{x:7.1f}" for x in p))

    normales = valeurs(lignes, "normale")
    floues = [valeurs(lignes, v) for v in variantes if v.startswith("flou")]
    floues = np.concatenate(floues) if floues else np.array([])

    if len(normales):
        print("\nSi SEUIL_NETTETE vaut ... :")
        print(f"  {'seuil':>6s}  {'photos normales refusées':>26s}  {'photos floues acceptées':>25s}")
        for seuil in SEUILS_A_TESTER:
            refusees = 100.0 * np.mean(normales < seuil)
            acceptees = 100.0 * np.mean(floues >= seuil) if len(floues) else float("nan")
            print(f"  {seuil:6d}  {refusees:25.0f} %  {acceptees:24.0f} %")

        p05 = float(np.percentile(normales, 5))
        if len(floues):
            p95_floues = float(np.percentile(floues, 95))
            if p05 > p95_floues:
                print(f"\nSuggestion : SEUIL_NETTETE = {round((p05 + p95_floues) / 2)} "
                      f"(entre le 5e centile des photos normales, {p05:.0f}, et le 95e des floues, {p95_floues:.0f}).")
            else:
                print(f"\nLes distributions se chevauchent (5e centile des normales : {p05:.0f} ; 95e des floues : "
                      f"{p95_floues:.0f}). Choisissez le seuil qui refuse peu de photos normales (colonne de gauche) "
                      "et dites-le à P2 avant de publier.")
        else:
            print(f"\nSuggestion : un seuil proche de {round(p05 * 0.8)} (80 % du 5e centile des photos normales).")


def enregistrer_csv(lignes, chemin):
    colonnes = ["image", "variante", "verdict", "nb_visages", "largeur_relative", "nettete"]
    with open(chemin, "w", newline="", encoding="utf-8") as f:
        ecrivain = csv.DictWriter(f, fieldnames=colonnes)
        ecrivain.writeheader()
        for l in lignes:
            ecrivain.writerow({c: l.get(c) for c in colonnes})
    print(f"\nMesures enregistrées dans {chemin}")


def main(argv=None) -> int:
    parseur = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parseur.add_argument("--n", type=int, default=100, help="nombre de photos (défaut : 100)")
    parseur.add_argument("--dossier", help="dossier de photos à mesurer, au lieu de LFW")
    parseur.add_argument("--graine", type=int, default=0, help="graine du tirage au sort des photos LFW")
    parseur.add_argument("--csv", default="nettete_mesures.csv")
    arguments = parseur.parse_args(argv)

    images = images_dossier(arguments.dossier, arguments.n) if arguments.dossier else images_lfw(arguments.n, arguments.graine)
    if not images:
        print("Aucune image trouvée.")
        return 1
    lignes = mesurer(images)
    afficher(lignes)
    enregistrer_csv(lignes, arguments.csv)
    return 0


if __name__ == "__main__":
    sys.exit(main())
