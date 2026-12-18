import cv2
import numpy as np

MODELE = "models/face_detection_yunet_2023mar.onnx"


class ErreurPhoto(Exception):
    pass


def verifier_photo(octets: bytes) -> None:
    img = cv2.imdecode(np.frombuffer(octets, np.uint8), cv2.IMREAD_COLOR)
    if img is None:
        raise ErreurPhoto("Fichier illisible : choisissez une image JPG ou PNG.")
    h, w = img.shape[:2]
    if min(h, w) < 200:
        raise ErreurPhoto("Image trop petite (minimum 200 pixels).")

    # YuNet détecte mieux quand l'image n'est pas énorme
    if max(h, w) > 640:
        k = 640 / max(h, w)
        img = cv2.resize(img, (int(w * k), int(h * k)))
        h, w = img.shape[:2]

    detecteur = cv2.FaceDetectorYN.create(
        MODELE, "", (w, h), score_threshold=0.8, nms_threshold=0.3
    )
    detecteur.setInputSize((w, h))
    _, visages = detecteur.detect(img)
    print(f"[verif_visage] visages détectés : {0 if visages is None else len(visages)}")
    if visages is not None:
        for v in visages:
            print(
                f"   score={v[14]:.2f} x={v[0]:.0f} y={v[1]:.0f} largeur={v[2]:.0f}"
            )

    if visages is None or len(visages) == 0:
        raise ErreurPhoto("Aucun visage détecté : ce n'est pas une photo de visage.")

    # Garder le meilleur visage, puis écarter les doublons (même visage détecté deux fois)
    visages = sorted(visages, key=lambda v: v[14], reverse=True)
    principal = visages[0]
    cx, cy = principal[0] + principal[2] / 2, principal[1] + principal[3] / 2
    autres = [
        v
        for v in visages[1:]
        if v[14] >= 0.8
        and ((v[0] + v[2] / 2 - cx) ** 2 + (v[1] + v[3] / 2 - cy) ** 2) ** 0.5
        > 0.5 * principal[2]
    ]
    if autres:
        raise ErreurPhoto(
            "Plusieurs visages détectés : une seule personne par photo."
        )
    visages = [principal]

    x, y, fw, fh = [int(v) for v in visages[0][:4]]
    print(f"[verif_visage] visage : largeur {fw}px sur image {w}px ({fw / w:.0%})")
    if fw < 0.15 * w:
        raise ErreurPhoto("Visage trop petit : rapprochez-vous.")

    zone = img[max(y, 0) : y + fh, max(x, 0) : x + fw]
    if zone.size == 0:
        raise ErreurPhoto("Visage mal cadré : refaites la photo.")

    # Taille fixe : le score ne dépend plus de la résolution de la photo
    zone = cv2.resize(zone, (128, 128))
    gris = cv2.cvtColor(zone, cv2.COLOR_BGR2GRAY)
    nettete = cv2.Laplacian(gris, cv2.CV_64F).var()
    print(f"[verif_visage] netteté = {nettete:.1f}")
    if nettete < 100:
        raise ErreurPhoto("Photo floue : refaites-la avec un meilleur éclairage.")