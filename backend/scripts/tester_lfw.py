"""Test des 3 pièges de LFW (à lancer en J1 de la semaine 2).

Lancer depuis backend/ :  python scripts/tester_lfw.py
Le premier lancement télécharge LFW (plusieurs centaines de Mo).
"""
from pathlib import Path

import cv2
import numpy as np
from sklearn.datasets import fetch_lfw_people

SORTIE = Path("donnees_test")
SORTIE.mkdir(exist_ok=True)

# Piège 1 : slice_=None pour garder l'image complète (250x250).
lfw = fetch_lfw_people(
    min_faces_per_person=2, color=True, slice_=None, resize=1.0
)
print("Forme des images :", lfw.images.shape)  # attendu : (N, 250, 250, 3)
print("Type :", lfw.images.dtype)

img = lfw.images[0]
# Piège 3 : échelle des pixels (0-255 ou 0-1) puis uint8.
print("Min / max :", float(img.min()), float(img.max()))
if img.max() <= 1.0:
    img = img * 255.0
img = np.clip(img, 0, 255).astype(np.uint8)

# Piège 2 : scikit-learn donne du RGB, OpenCV attend du BGR.
bgr = cv2.cvtColor(img, cv2.COLOR_RGB2BGR)
cv2.imwrite(str(SORTIE / "lfw_correct.png"), bgr)
cv2.imwrite(str(SORTIE / "lfw_sans_conversion.png"), img)  # volontairement faux

relue = cv2.imread(str(SORTIE / "lfw_correct.png"))
print("Image relue :", relue.shape, relue.dtype)
print("Ouvre les deux PNG : lfw_correct.png doit avoir de vraies couleurs,")
print("lfw_sans_conversion.png doit avoir les couleurs inversées (bleu/rouge).")