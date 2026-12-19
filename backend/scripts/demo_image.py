"""Démo : détecte les visages d'une photo, dessine les boîtes avec le score,
et affiche la ressemblance avec l'étudiant enregistré.

    python scripts/demo_image.py classe.jpg --reference salma.jpg --sortie resultat.jpg

--reference : photo d'inscription de l'étudiant (un seul visage net).
Sans --reference, seules les boîtes et les scores sont dessinés.
"""

import argparse
import os
import sys

import cv2

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import visage_service as vs  # noqa: E402

VERT, ROUGE, BLEU = (0, 170, 0), (0, 0, 220), (220, 120, 0)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("image")
    p.add_argument("--reference")
    p.add_argument("--sortie", default="demo_resultat.jpg")
    p.add_argument("--seuil", type=float, default=0.36, help="ressemblance minimale pour « reconnu »")
    p.add_argument("--seuil-nettete", type=float, default=None,
                   help="réservé aux photos LFW (ex. 30) ; défaut : seuil normal (100)")
    a = p.parse_args()

    image = cv2.imread(a.image, cv2.IMREAD_COLOR)
    if image is None:
        print("Image illisible :", a.image)
        return 1

    reference = None
    if a.reference:
        try:
            with open(a.reference, "rb") as f:
                reference = vs.empreinte_inscription(f.read(), seuil_nettete=a.seuil_nettete)
        except vs.PhotoRefusee as e:
            print(f"Photo de référence refusée ({e.code}) : {e.message}")
            return 1

    visages = vs.visages_de_image(image)
    sims = [vs.ressemblance(reference, v["empreinte"]) if reference else None for v in visages]
    meilleur = max(range(len(visages)), key=lambda i: sims[i]) if reference and visages else None

    for i, v in enumerate(visages):
        x, y, w, h = v["boite"]
        couleur = BLEU
        texte = f"{v['score']:.2f}"
        if sims[i] is not None:
            reconnu = i == meilleur and sims[i] >= a.seuil
            couleur = VERT if reconnu else ROUGE
            texte += f" | sim {sims[i]:.2f}" + (" RECONNU" if reconnu else "")
        cv2.rectangle(image, (x, y), (x + w, y + h), couleur, 2)
        cv2.putText(image, texte, (x, max(15, y - 6)), cv2.FONT_HERSHEY_SIMPLEX, 0.5, couleur, 1, cv2.LINE_AA)

    cv2.imwrite(a.sortie, image)
    print(f"{len(visages)} visages détectés. Image écrite : {a.sortie}")
    if reference and meilleur is not None:
        print(f"Meilleure ressemblance : {sims[meilleur]:.3f} (seuil {a.seuil})")
    return 0


if __name__ == "__main__":
    sys.exit(main())