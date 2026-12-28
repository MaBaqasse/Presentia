"""POST /appel-visage et GET /sante (CONTRAT_IA.md, point 4)."""

import json
import os
import tempfile
import time

import cv2
from fastapi import APIRouter, Depends, File, Form, UploadFile
from fastapi.responses import JSONResponse

from auth_firebase import _db, enseignant_requis
from reponse_visage import construire_reponse, ligne, valider_reponse
from visage_service import ressemblance, visages_de_image

try:  # brique de P3
    from extraction_images import extraire_images
except ImportError:
    extraire_images = None

try:  # brique de P5
    from matching_visage import decider
except ImportError:
    decider = None

router = APIRouter()

SEUIL_FACTICE = 0.36  # valeur de départ d'OpenCV pour SFace ; réglée en semaine 3
# Les empreintes sont dans Firestore (collection visages), écrites par comptes.py.
# Pour un essai sans Firebase : PRESENTIA_EMPREINTES = fichier JSON {"<uid>": [128 nombres]}.
FICHIER_EMPREINTES = os.environ.get("PRESENTIA_EMPREINTES")


def _erreur(statut: int, code: str, message: str) -> JSONResponse:
    return JSONResponse(status_code=statut, content={"erreur": code, "message": message})


def _empreintes(ids: list) -> dict:
    """Empreintes des seuls étudiants du groupe. Un étudiant absent du résultat est "sans photo"."""
    if FICHIER_EMPREINTES:
        with open(FICHIER_EMPREINTES, encoding="utf-8") as f:
            return json.load(f)
    if not ids:
        return {}
    db = _db()
    refs = [db.collection("visages").document(i) for i in ids]
    return {d.id: d.to_dict()["empreinte"] for d in db.get_all(refs)
            if d.exists and d.to_dict().get("empreinte")}


def _extraire_simple(chemin: str, nb: int = 4) -> list:
    """Brique factice : nb images à intervalle fixe."""
    cap = cv2.VideoCapture(chemin)
    total = int(cap.get(cv2.CAP_PROP_FRAME_COUNT)) if cap.isOpened() else 0
    if total <= 0:
        cap.release()
        raise ValueError("vidéo illisible")
    images = []
    for k in range(nb):
        cap.set(cv2.CAP_PROP_POS_FRAMES, int((k + 0.5) * total / nb))
        ok, image = cap.read()
        if ok:
            images.append({"image": image})
    cap.release()
    if not images:
        raise ValueError("vidéo illisible")
    return images


def _decider_simple(visages_par_image, etudiants, empreintes) -> dict:
    """Brique factice : meilleure ressemblance par étudiant, sans association un pour un."""
    nb_images = len(visages_par_image)
    lignes = []
    for e in etudiants:
        ref = empreintes.get(e["id"])
        if ref is None:
            lignes.append(ligne(e["id"], "sansPhoto", None, 0, None, nb_images))
            continue
        meilleures = [
            max((ressemblance(ref, v["empreinte"]) for v in visages), default=0.0)
            for visages in visages_par_image
        ]
        vues = sum(1 for s in meilleures if s >= SEUIL_FACTICE)
        confiance = max(0, min(100, round(max(meilleures) * 100)))
        if vues > 0:
            lignes.append(ligne(e["id"], "reconnu", "present", confiance, vues, nb_images))
        else:
            lignes.append(ligne(e["id"], "nonReconnu", "absent", confiance, 0, nb_images))
    return construire_reponse(lignes, 0, nb_images)


@router.get("/sante")
def sante():
    return {"ok": True}


@router.post("/appel-visage")
def appel_visage(video: UploadFile = File(...), groupe: str = Form(...),
                 _uid=Depends(enseignant_requis)):
    try:
        etudiants = json.loads(groupe)
        assert isinstance(etudiants, list) and all(isinstance(e, dict) and "id" in e for e in etudiants)
    except (ValueError, AssertionError):
        return _erreur(400, "serveur", "Le champ groupe doit être une liste JSON d'étudiants avec un id.")

    descripteur, chemin = tempfile.mkstemp(suffix=".mp4")
    try:
        with os.fdopen(descripteur, "wb") as f:
            f.write(video.file.read())

        t0 = time.perf_counter()
        try:
            images = (extraire_images or _extraire_simple)(chemin)
        except Exception as erreur:  # ErreurVideo (P3) ou vidéo illisible
            return _erreur(422, "video_illisible", str(erreur) or "Vidéo illisible.")
        t1 = time.perf_counter()

        visages_par_image = [visages_de_image(i["image"]) for i in images]
        t2 = time.perf_counter()
        if not any(visages_par_image):
            return _erreur(422, "aucun_visage_detecte", "Aucun visage détecté dans la vidéo.")

        reponse = (decider or _decider_simple)(visages_par_image, etudiants,
                                          _empreintes([e["id"] for e in etudiants]))
        t3 = time.perf_counter()
        # Seulement des durées, aucune donnée personnelle.
        print(f"[appel-visage] extraction {t1 - t0:.1f}s, détection+empreintes {t2 - t1:.1f}s, "
              f"décision {t3 - t2:.1f}s, total {t3 - t0:.1f}s")

        try:
            valider_reponse(reponse)  # contrôle aussi le travail de P5
        except ValueError as erreur:
            return _erreur(500, "serveur", f"Réponse non conforme au contrat : {erreur}")
        return reponse
    except Exception as erreur:
        return _erreur(500, "serveur", f"Erreur du serveur : {erreur}")
    finally:
        if os.path.exists(chemin):
            os.remove(chemin)  # la vidéo est supprimée dans tous les cas