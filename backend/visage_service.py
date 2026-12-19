"""Détection des visages (YuNet) et empreintes (SFace) : volet de P1.

Contrat : voir CONTRAT_IA.md (version 0.3).

Trois fonctions à connaître :

* empreinte_inscription(octets_image, *, seuil_nettete=None) : photo d'inscription d'un étudiant.
  Doit contenir EXACTEMENT un visage net. Renvoie l'empreinte (128 nombres) ou lève PhotoRefusee.
  Utilisée par comptes.py et importer_visages.py (P2).
  Le paramètre seuil_nettete est RÉSERVÉ au script d'import de LFW (photos plus petites et moins
  nettes). comptes.py, /verifier-photo, /creer et routes_visage.py ne doivent jamais le transmettre :
  ils utilisent SEUIL_NETTETE, pour que tous donnent le même verdict.
* visages_de_image(image) : tous les visages d'une image de la classe, avec leur empreinte.
  Utilisée par routes_visage.py et matching_visage.py (P5).
* ressemblance(e1, e2) : similarité cosinus entre deux empreintes.

Tous les réglages sont en tête de fichier : ils sont définis UNE seule fois, ici.
"""

from __future__ import annotations

import os
import threading

import cv2
import numpy as np

# ---------------------------------------------------------------------------
# Réglages (valeurs de départ ; ceux de P2 pour la photo d'inscription)
# ---------------------------------------------------------------------------

# Photo d'inscription
COTE_MIN_IMAGE = 200        # plus petit côté de l'image d'origine, en pixels
TAILLE_MAX = 640            # plus grand côté après réduction (jamais agrandie)
LARGEUR_MIN_VISAGE = 0.15   # largeur du visage / largeur de l'image : en dessous, "trop_petite"
SEUIL_NETTETE = 100.0       # variance du Laplacien du visage en 128x128 : en dessous, "floue"
TAILLE_NETTETE = 128        # côté du carré dans lequel on mesure la netteté

# Règle anti-doublon (même visage détecté deux fois), pour la photo d'inscription
DOUBLON_SCORE_MIN = 0.8     # un 2e visage ne compte que si son score est >= à cette valeur
DOUBLON_DISTANCE = 0.5      # ... ET si son centre est à plus de 0,5 x la largeur du visage principal

# YuNet
SCORE_MIN_DETECTION = 0.8
NMS_SEUIL = 0.3
TOP_K = 5000

# Images de la classe : réglages propres (la photo d'inscription garde SCORE_MIN_DETECTION).
# À modifier seulement après mesure avec scripts/mesurer_detection.py.
SCORE_MIN_CLASSE = 0.8      # score YuNet minimal pour un visage de la classe
MORCEAUX_CLASSE = None      # None, ou (colonnes, lignes) : ex. (2, 2) pour détecter par morceaux
RECOUVREMENT_MORCEAUX = 0.2 # marge ajoutée de chaque côté d'un morceau (part de sa taille)
NMS_FUSION_IOU = 0.4        # deux boîtes qui se recouvrent plus que ça sont le même visage
NMS_FUSION_INCLUSION = 0.7  # ... ou si l'une est incluse à plus de 70 % dans l'autre

# Images de la classe (extraites de la vidéo) : on ne réduit que les très grandes images,
# parce que les visages du fond de la classe sont petits.
TAILLE_MAX_CLASSE = 1920

# Fichiers des modèles (téléchargés par scripts/telecharger_modeles.py)
DOSSIER_MODELES = os.environ.get(
    "PRESENTIA_MODELES",
    os.path.join(os.path.dirname(os.path.abspath(__file__)), "models"),
)
FICHIER_YUNET = "face_detection_yunet_2023mar.onnx"
FICHIER_SFACE = "face_recognition_sface_2021dec.onnx"

# ---------------------------------------------------------------------------
# Erreurs
# ---------------------------------------------------------------------------

MESSAGES = {
    "image_illisible": "Le fichier n'est pas une image lisible.",
    "aucun_visage": "Aucun visage détecté. Utilisez une photo de face, bien éclairée.",
    "plusieurs_visages": "Plusieurs visages détectés. La photo doit contenir un seul visage.",
    "trop_petite": "Le visage est trop petit. Rapprochez-vous ou recadrez la photo.",
    "floue": "La photo est floue. Utilisez une photo nette.",
}


class PhotoRefusee(Exception):
    """La photo d'inscription est refusée.

    code    : "image_illisible", "aucun_visage", "plusieurs_visages", "trop_petite" ou "floue"
    message : texte français, affiché tel quel à l'administrateur
    """

    def __init__(self, code: str, message: str):
        super().__init__(message)
        self.code = code
        self.message = message


class ModelesIntrouvables(RuntimeError):
    """Les fichiers YuNet et SFace ne sont pas dans le dossier des modèles."""


# ---------------------------------------------------------------------------
# Chargement des modèles (une seule fois, protégé par un verrou)
# ---------------------------------------------------------------------------

_verrou = threading.Lock()
_detecteur = None
_reconnaisseur = None


def _charger() -> None:
    """À appeler avec le verrou pris."""
    global _detecteur, _reconnaisseur
    if _detecteur is not None and _reconnaisseur is not None:
        return
    yunet = os.path.join(DOSSIER_MODELES, FICHIER_YUNET)
    sface = os.path.join(DOSSIER_MODELES, FICHIER_SFACE)
    manquants = [p for p in (yunet, sface) if not os.path.isfile(p)]
    if manquants:
        raise ModelesIntrouvables(
            "Modèles introuvables : " + ", ".join(manquants)
            + ". Lancez : python scripts/telecharger_modeles.py"
        )
    _detecteur = cv2.FaceDetectorYN.create(
        yunet, "", (320, 320), SCORE_MIN_DETECTION, NMS_SEUIL, TOP_K
    )
    _reconnaisseur = cv2.FaceRecognizerSF.create(sface, "")


def _detecter(image: np.ndarray, score_min: float | None = None) -> np.ndarray:
    """Détection YuNet. Renvoie un tableau (n, 15) : x, y, largeur, hauteur,
    10 coordonnées de repères du visage, puis le score.
    score_min : None = SCORE_MIN_DETECTION."""
    with _verrou:
        _charger()
        hauteur, largeur = image.shape[:2]
        _detecteur.setInputSize((int(largeur), int(hauteur)))
        _detecteur.setScoreThreshold(SCORE_MIN_DETECTION if score_min is None else float(score_min))
        _, visages = _detecteur.detect(image)
    if visages is None:
        return np.empty((0, 15), dtype=np.float32)
    return np.asarray(visages, dtype=np.float32)


def _empreinte(image: np.ndarray, visage: np.ndarray) -> list[float]:
    """Empreinte SFace (128 nombres) d'un visage détecté par _detecter."""
    ligne = np.ascontiguousarray(visage, dtype=np.float32)
    with _verrou:
        _charger()
        aligne = _reconnaisseur.alignCrop(image, ligne)
        vecteur = _reconnaisseur.feature(aligne)
    return [float(v) for v in np.asarray(vecteur).reshape(-1)]


# ---------------------------------------------------------------------------
# Outils sur les images
# ---------------------------------------------------------------------------


def bgr_uint8(image) -> np.ndarray:
    """Convertit une image RGB (par exemple celle de scikit-learn / LFW) en image
    BGR uint8 de 0 à 255, ce que veut OpenCV.

    scikit-learn renvoie des décimaux entre 0 et 1 : sans cette conversion, l'image est noire.
    """
    tableau = np.asarray(image)
    if tableau.ndim != 3 or tableau.shape[2] != 3:
        raise ValueError("image couleur attendue, de forme (hauteur, largeur, 3)")
    if tableau.dtype != np.uint8:
        tableau = tableau.astype(np.float32)
        if tableau.max() <= 1.0:
            tableau = tableau * 255.0
        tableau = np.clip(tableau, 0, 255).astype(np.uint8)
    return np.ascontiguousarray(tableau[:, :, ::-1])  # RGB -> BGR


def _reduire(image: np.ndarray, cote_max: int) -> tuple[np.ndarray, float]:
    """Réduit l'image pour que son plus grand côté ne dépasse pas cote_max.
    Ne l'agrandit jamais. Renvoie (image, échelle)."""
    hauteur, largeur = image.shape[:2]
    plus_grand = max(hauteur, largeur)
    if plus_grand <= cote_max:
        return image, 1.0
    echelle = cote_max / plus_grand
    taille = (max(1, int(round(largeur * echelle))), max(1, int(round(hauteur * echelle))))
    return cv2.resize(image, taille, interpolation=cv2.INTER_AREA), echelle


def _decoder(octets_image) -> np.ndarray | None:
    """Décode des octets (JPEG, PNG...) en image BGR. None si illisible.
    L'orientation EXIF des photos de téléphone est appliquée par OpenCV."""
    try:
        if not octets_image:
            return None
        donnees = np.frombuffer(octets_image, dtype=np.uint8)
        if donnees.size == 0:
            return None
        return cv2.imdecode(donnees, cv2.IMREAD_COLOR)
    except (cv2.error, TypeError, ValueError):
        return None


def nettete_visage(image: np.ndarray, boite) -> float:
    """Netteté d'un visage : variance du Laplacien du visage redimensionné en 128x128.
    Plus c'est grand, plus c'est net (repères de P2 : flou 6,7 ; selfie 302 ; studio 570)."""
    x, y, largeur, hauteur = (int(round(float(v))) for v in boite[:4])
    x0, y0 = max(0, x), max(0, y)
    x1, y1 = min(image.shape[1], x + largeur), min(image.shape[0], y + hauteur)
    if x1 - x0 < 2 or y1 - y0 < 2:
        return 0.0
    morceau = image[y0:y1, x0:x1]
    reduction = min(morceau.shape[:2]) >= TAILLE_NETTETE
    morceau = cv2.resize(
        morceau,
        (TAILLE_NETTETE, TAILLE_NETTETE),
        interpolation=cv2.INTER_AREA if reduction else cv2.INTER_LINEAR,
    )
    gris = cv2.cvtColor(morceau, cv2.COLOR_BGR2GRAY)
    return float(cv2.Laplacian(gris, cv2.CV_64F).var())


def _visages_distincts(visages: np.ndarray) -> np.ndarray:
    """Règle anti-doublon de P2. Après tri par score décroissant, un 2e visage ne compte que
    si son score est >= DOUBLON_SCORE_MIN ET si son centre est à plus de DOUBLON_DISTANCE x
    la largeur du visage principal. Sinon, c'est le même visage détecté deux fois.
    Le visage principal (meilleur score) est renvoyé en premier."""
    if len(visages) <= 1:
        return visages
    tries = visages[np.argsort(-visages[:, 14])]
    principal = tries[0]
    centre_x = principal[0] + principal[2] / 2
    centre_y = principal[1] + principal[3] / 2
    distance_min = DOUBLON_DISTANCE * principal[2]
    gardes = [principal]
    for autre in tries[1:]:
        if autre[14] < DOUBLON_SCORE_MIN:
            continue
        distance = np.hypot(autre[0] + autre[2] / 2 - centre_x, autre[1] + autre[3] / 2 - centre_y)
        if distance > distance_min:
            gardes.append(autre)
    return np.array(gardes, dtype=np.float32)


# ---------------------------------------------------------------------------
# Photo d'inscription
# ---------------------------------------------------------------------------


def _evaluer(octets_image, seuil_nettete=None):
    """Analyse une photo d'inscription. Renvoie (mesures, image_reduite, visage_principal).

    mesures["verdict"] vaut None si la photo est acceptée, sinon le code du refus.
    Les mesures (nombre de visages, largeur relative, netteté) sont remplies même quand la
    photo est refusée : le script mesurer_nettete.py s'en sert pour régler les seuils.
    Ordre des contrôles : image illisible, image trop petite, aucun visage, plusieurs
    visages, visage trop petit, photo floue.

    seuil_nettete : None (par défaut) utilise SEUIL_NETTETE. Seul le contrôle "floue" change ;
    tous les autres refus restent identiques.
    """
    seuil = SEUIL_NETTETE if seuil_nettete is None else seuil_nettete
    mesures = {"verdict": None, "nb_visages": 0, "largeur_relative": None, "nettete": None}

    image = _decoder(octets_image)
    if image is None:
        mesures["verdict"] = "image_illisible"
        return mesures, None, None

    hauteur, largeur = image.shape[:2]
    if min(hauteur, largeur) < COTE_MIN_IMAGE:
        mesures["verdict"] = "trop_petite"
        return mesures, None, None

    image, _ = _reduire(image, TAILLE_MAX)
    visages = _visages_distincts(_detecter(image))
    mesures["nb_visages"] = int(len(visages))
    if len(visages) == 0:
        mesures["verdict"] = "aucun_visage"
        return mesures, image, None

    principal = visages[0]
    mesures["largeur_relative"] = float(principal[2]) / image.shape[1]
    mesures["nettete"] = nettete_visage(image, principal)

    if len(visages) > 1:
        mesures["verdict"] = "plusieurs_visages"
    elif mesures["largeur_relative"] < LARGEUR_MIN_VISAGE:
        mesures["verdict"] = "trop_petite"
    elif mesures["nettete"] < seuil:
        mesures["verdict"] = "floue"
    return mesures, image, principal


def mesurer_photo(octets_image) -> dict:
    """Mesures d'une photo d'inscription, sans lever d'erreur :
    {"verdict", "nb_visages", "largeur_relative", "nettete"}. Pour les scripts de réglage."""
    return _evaluer(octets_image)[0]


def empreinte_inscription(octets_image: bytes, *, seuil_nettete: float | None = None) -> list[float]:
    """Photo d'inscription d'un étudiant : doit contenir EXACTEMENT un visage net.

    Renvoie l'empreinte (liste de 128 nombres) ou lève PhotoRefusee(code, message).

    seuil_nettete : réservé au script d'import de LFW. Par défaut (None), c'est SEUIL_NETTETE.
    Ne jamais le transmettre depuis une route de l'API.
    """
    mesures, image, visage = _evaluer(octets_image, seuil_nettete)
    code = mesures["verdict"]
    if code is not None:
        raise PhotoRefusee(code, MESSAGES[code])
    return _empreinte(image, visage)


# ---------------------------------------------------------------------------
# Détection par morceaux (images de la classe)
# ---------------------------------------------------------------------------


def _appel_detecter(image: np.ndarray, score_min) -> np.ndarray:
    return _detecter(image) if score_min is None else _detecter(image, score_min)


def _decoupe(taille: int, n: int, recouvrement: float) -> list[tuple[int, int]]:
    if n <= 1:
        return [(0, taille)]
    pas = taille / n
    marge = pas * recouvrement
    return [(int(max(0, i * pas - marge)), int(min(taille, (i + 1) * pas + marge))) for i in range(n)]


def _recouvrement(a, b) -> tuple[float, float]:
    """(IoU, part de la plus petite boîte contenue dans l'autre)."""
    ax0, ay0, ax1, ay1 = a[0], a[1], a[0] + a[2], a[1] + a[3]
    bx0, by0, bx1, by1 = b[0], b[1], b[0] + b[2], b[1] + b[3]
    largeur = max(0.0, min(ax1, bx1) - max(ax0, bx0))
    hauteur = max(0.0, min(ay1, by1) - max(ay0, by0))
    inter = largeur * hauteur
    aire_a, aire_b = a[2] * a[3], b[2] * b[3]
    union = aire_a + aire_b - inter
    iou = inter / union if union > 0 else 0.0
    inclusion = inter / min(aire_a, aire_b) if min(aire_a, aire_b) > 0 else 0.0
    return float(iou), float(inclusion)


def _fusion_nms(visages: np.ndarray) -> np.ndarray:
    """Garde le meilleur score parmi les boîtes qui désignent le même visage."""
    if len(visages) <= 1:
        return visages
    gardes: list[int] = []
    for i in np.argsort(-visages[:, 14]):
        meme = False
        for j in gardes:
            iou, inclusion = _recouvrement(visages[i], visages[j])
            if iou > NMS_FUSION_IOU or inclusion > NMS_FUSION_INCLUSION:
                meme = True
                break
        if not meme:
            gardes.append(int(i))
    return visages[gardes]


def _detecter_morceaux(image: np.ndarray, score_min, colonnes: int, lignes: int) -> np.ndarray:
    """Détection sur l'image entière puis sur chaque morceau (avec recouvrement) ;
    les boîtes et repères sont ramenés dans les coordonnées de l'image entière."""
    hauteur, largeur = image.shape[:2]
    toutes = [_appel_detecter(image, score_min)]
    for y0, y1 in _decoupe(hauteur, lignes, RECOUVREMENT_MORCEAUX):
        for x0, x1 in _decoupe(largeur, colonnes, RECOUVREMENT_MORCEAUX):
            morceau = np.ascontiguousarray(image[y0:y1, x0:x1])
            if morceau.shape[0] < 32 or morceau.shape[1] < 32:
                continue
            visages = _appel_detecter(morceau, score_min).copy()
            if len(visages):
                visages[:, [0, 4, 6, 8, 10, 12]] += x0
                visages[:, [1, 5, 7, 9, 11, 13]] += y0
            toutes.append(visages)
    return _fusion_nms(np.concatenate(toutes, axis=0))


def _detecter_classe(image: np.ndarray, score_min=None, morceaux=None) -> np.ndarray:
    """Détection des visages d'une image de la classe, avec les réglages SCORE_MIN_CLASSE / MORCEAUX_CLASSE."""
    score = SCORE_MIN_CLASSE if score_min is None else score_min
    if score == SCORE_MIN_DETECTION:
        score = None  # réglage par défaut de YuNet
    grille = MORCEAUX_CLASSE if morceaux is None else morceaux
    if grille:
        return _detecter_morceaux(image, score, int(grille[0]), int(grille[1]))
    return _appel_detecter(image, score)


# ---------------------------------------------------------------------------
# Images de la classe
# ---------------------------------------------------------------------------


def visages_de_image(image: np.ndarray, *, score_min: float | None = None, morceaux=None) -> list[dict]:
    """Tous les visages d'une image de la classe.

    image : tableau NumPy uint8 de forme (hauteur, largeur, 3), en BGR.
    score_min et morceaux : réglages facultatifs de la détection
    (défaut : SCORE_MIN_CLASSE et MORCEAUX_CLASSE).
    Renvoie une liste de {"boite": [x, y, largeur, hauteur], "score": float, "empreinte": [128 nombres]}.
    La boîte est exprimée dans les coordonnées de l'image reçue.
    """
    if (
        not isinstance(image, np.ndarray)
        or image.dtype != np.uint8
        or image.ndim != 3
        or image.shape[2] != 3
    ):
        raise ValueError(
            "image attendue : tableau NumPy uint8 de forme (hauteur, largeur, 3), en BGR "
            "(pour une image RGB ou de LFW, utilisez bgr_uint8)"
        )
    reduite, echelle = _reduire(image, TAILLE_MAX_CLASSE)
    resultats = []
    for visage in _detecter_classe(reduite, score_min, morceaux):
        x, y, largeur, hauteur = (float(v) / echelle for v in visage[:4])
        resultats.append(
            {
                "boite": [int(round(x)), int(round(y)), int(round(largeur)), int(round(hauteur))],
                "score": float(visage[14]),
                "empreinte": _empreinte(reduite, visage),
            }
        )
    return resultats


def ressemblance(empreinte_a, empreinte_b) -> float:
    """Similarité cosinus entre deux empreintes (1 = identiques). 0 si une empreinte est nulle."""
    a = np.asarray(empreinte_a, dtype=np.float64).reshape(-1)
    b = np.asarray(empreinte_b, dtype=np.float64).reshape(-1)
    norme = np.linalg.norm(a) * np.linalg.norm(b)
    if norme == 0:
        return 0.0
    return float(np.dot(a, b) / norme)
