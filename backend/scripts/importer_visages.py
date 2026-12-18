"""Importe un groupe de test LFW (par défaut G1) : comptes + empreintes.

À lancer depuis backend/ :
    python scripts/importer_visages.py --test          (3 pièges LFW)
    python scripts/importer_visages.py --mesure 100    (netteté et refus sur 100 photos)
    python scripts/importer_visages.py --nombre 28     (crée le groupe)

Le script peut être relancé : les comptes existants sont conservés et les
empreintes manquantes sont complétées (utile quand visage_service.py arrive).
Aucune photo n'est conservée, seule l'empreinte est enregistrée.
"""
import argparse
import collections
import contextlib
import io
import json
import os
import random
import re
import secrets
import string
import sys
import tempfile
import unicodedata
from pathlib import Path

import cv2
import numpy as np

# Le script vit dans backend/scripts/ ; comptes.py et models/ sont dans backend/.
RACINE_BACKEND = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RACINE_BACKEND))
os.chdir(RACINE_BACKEND)  # verif_visage.py lit "models/..." en chemin relatif

import comptes  # noqa: E402  (réutilise _empreinte : un seul jeu de seuils)
from firebase_admin import auth, firestore  # noqa: E402

GRAINE = 42  # même choix de personnes à chaque lancement
DOSSIER_TEST = RACINE_BACKEND.parent / "donnees_test"
SEUIL_NETTETE = 60  # seuil de netteté passé à comptes._empreinte


# ---------------------------------------------------------------------------
# LFW : les trois pièges du rapport (slice_, RGB/BGR, échelle des pixels)
# ---------------------------------------------------------------------------

def charger_lfw():
    from sklearn.datasets import fetch_lfw_people

    print("Chargement de LFW...")
    return fetch_lfw_people(
        min_faces_per_person=2,
        color=True,
        slice_=None,   # images complètes 250x250, pas la zone rognée
        resize=1.0,
    )


def en_bgr_uint8(image_rgb) -> np.ndarray:
    """scikit-learn donne du RGB, souvent en float ; OpenCV veut du BGR uint8."""
    img = np.asarray(image_rgb)
    if img.dtype != np.uint8:
        if img.max() <= 1.0:      # échelle 0..1 -> 0..255
            img = img * 255.0
        img = np.clip(img, 0, 255).astype(np.uint8)
    return cv2.cvtColor(img, cv2.COLOR_RGB2BGR)


def en_jpeg(image_bgr: np.ndarray) -> bytes:
    ok, tampon = cv2.imencode(".jpg", image_bgr, [cv2.IMWRITE_JPEG_QUALITY, 95])
    if not ok:
        raise RuntimeError("Encodage JPEG impossible")
    return tampon.tobytes()


def motif(e: Exception) -> str:
    return str(getattr(e, "detail", e))


def verifier_pieges(lfw) -> bool:
    """Teste slice_=None, RGB vers BGR et uint8 sur une image écrite puis relue."""
    brute = lfw.images[0]
    print(f"Image brute : forme {brute.shape}, type {brute.dtype}, "
          f"min {brute.min():.2f}, max {brute.max():.2f}")
    bon = True
    if brute.shape[:2] != (250, 250):
        print("  PROBLEME : taille attendue 250x250 (slice_=None).")
        bon = False
    bgr = en_bgr_uint8(brute)
    print(f"Après conversion : type {bgr.dtype}, min {bgr.min()}, max {bgr.max()}")
    if bgr.max() < 50:
        print("  PROBLEME : image presque noire, échelle des pixels fausse.")
        bon = False

    chemin = Path(tempfile.gettempdir()) / "lfw_test.png"
    cv2.imwrite(str(chemin), bgr)
    relue = cv2.imread(str(chemin))
    ecart = float(np.abs(relue.astype(int) - bgr.astype(int)).mean())
    print(f"Écriture puis relecture : écart moyen {ecart:.2f} (attendu 0)")
    if ecart > 1:
        bon = False

    # Verdict du vrai serveur sur cette photo
    try:
        res = comptes._empreinte(en_jpeg(bgr), seuil_nettete=SEUIL_NETTETE)
        etat = "empreinte calculée" if res is not None else \
            "photo acceptée (visage_service.py absent : pas d'empreinte)"
        print(f"Vérification de la photo : {etat}")
    except Exception as e:  # photo refusée
        print(f"Vérification de la photo : refusée ({motif(e)})")
    print("Résultat des 3 pièges :", "OK" if bon else "A CORRIGER")
    return bon


# ---------------------------------------------------------------------------
# Choix des personnes
# ---------------------------------------------------------------------------

def indices_par_personne(lfw):
    d = {}
    for i, cible in enumerate(lfw.target):
        d.setdefault(int(cible), []).append(i)
    return {c: idx for c, idx in d.items() if len(idx) >= 2}


def personnes_melangees(lfw):
    par_personne = indices_par_personne(lfw)
    candidats = sorted(par_personne)
    random.Random(GRAINE).shuffle(candidats)
    return par_personne, candidats


# ---------------------------------------------------------------------------
# Mesure : verdict réel du serveur + répartition de la netteté
# ---------------------------------------------------------------------------

def mesurer(lfw, n: int):
    """Ne crée rien. Sert à régler les seuils avec P1 (qui les centralise).

    Le verdict vient de comptes._empreinte (le vrai). La netteté est recalculée
    ici de la même façon que verif_visage.py, uniquement pour la répartition.
    """
    import verif_visage

    par_personne, candidats = personnes_melangees(lfw)
    detecteur = cv2.FaceDetectorYN.create(
        verif_visage.MODELE, "", (250, 250),
        score_threshold=0.8, nms_threshold=0.3,
    )
    verdicts = collections.Counter()
    nettetes = []
    sans_visage = 0

    for cible in candidats[:n]:
        img = en_bgr_uint8(lfw.images[par_personne[cible][0]])
        octets = en_jpeg(img)

        with contextlib.redirect_stdout(io.StringIO()):  # coupe les print
            try:
                comptes._empreinte(octets)  # seuil par défaut de l'API (100)
                verdicts["acceptée"] += 1
            except Exception as e:
                verdicts[motif(e)] += 1

        dec = cv2.imdecode(np.frombuffer(octets, np.uint8), cv2.IMREAD_COLOR)
        h, w = dec.shape[:2]
        detecteur.setInputSize((w, h))
        _, visages = detecteur.detect(dec)
        if visages is None or len(visages) == 0:
            sans_visage += 1
            continue
        meilleur = sorted(visages, key=lambda v: v[14], reverse=True)[0]
        x, y, fw, fh = [int(v) for v in meilleur[:4]]
        zone = dec[max(y, 0): y + fh, max(x, 0): x + fw]
        if zone.size == 0:
            sans_visage += 1
            continue
        gris = cv2.cvtColor(cv2.resize(zone, (128, 128)), cv2.COLOR_BGR2GRAY)
        nettetes.append(float(cv2.Laplacian(gris, cv2.CV_64F).var()))

    print(f"\n=== Verdict du serveur sur {n} photos LFW ===")
    for texte, nb in verdicts.most_common():
        print(f"  {nb:3d}  ({nb / n:.0%})  {texte}")

    if nettetes:
        q = np.percentile(nettetes, [10, 25, 50, 75, 90])
        print(f"\n=== Netteté sur {len(nettetes)} visages détectés "
              f"({sans_visage} sans visage) ===")
        print("  percentiles 10/25/50/75/90 : "
              + " / ".join(f"{v:.0f}" for v in q))
        print("  part des photos au-dessus de chaque seuil :")
        for seuil in (100, 80, 60, 40, 30):
            part = np.mean([v >= seuil for v in nettetes])
            print(f"    seuil {seuil:3d} : {part:.0%}")
    print("\nEnvoie ce résultat à P1 : c'est lui qui centralise les seuils.")


# ---------------------------------------------------------------------------
# Création des comptes
# ---------------------------------------------------------------------------

def separer_nom(nom_complet: str):
    parts = nom_complet.strip().split()
    if len(parts) == 1:
        return parts[0], parts[0]
    return " ".join(parts[:-1]), parts[-1]  # prénom(s), nom


def slug(texte: str) -> str:
    t = unicodedata.normalize("NFKD", texte).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]+", ".", t.lower()).strip(".")


def mot_de_passe() -> str:
    alphabet = string.ascii_letters + string.digits
    return "".join(secrets.choice(alphabet) for _ in range(16))


def importer(lfw, nombre: int, groupe_id: str):
    db = comptes._db()
    par_personne, candidats = personnes_melangees(lfw)

    manifeste, refus = [], []
    sans_empreinte = 0

    for cible in candidats:
        if len(manifeste) >= nombre:
            break
        nom_lfw = str(lfw.target_names[cible])
        i_enreg, i_test = par_personne[cible][0], par_personne[cible][1]
        octets = en_jpeg(en_bgr_uint8(lfw.images[i_enreg]))

        with contextlib.redirect_stdout(io.StringIO()):  # coupe les print
            try:
                empreinte = comptes._empreinte(octets, seuil_nettete=SEUIL_NETTETE)
            except Exception as e:
                refus.append((nom_lfw, motif(e)))
                continue

        rang = len(manifeste) + 1
        prenom, nom = separer_nom(nom_lfw)
        uid = f"lfw-{groupe_id}-{rang:03d}"
        email = f"lfw{rang:03d}.{slug(nom_lfw)}@example.com"

        try:
            auth.get_user(uid)
        except auth.UserNotFoundError:
            auth.create_user(
                uid=uid, email=email, password=mot_de_passe(),
                display_name=f"{prenom} {nom}",
            )

        champs = {
            "nom": nom, "prenom": prenom, "email": email,
            "role": "etudiant", "groupeId": groupe_id, "actif": True,
            "tokenFcm": None, "visageEnregistre": False,
        }
        if empreinte is not None:
            db.collection(comptes.COL_VISAGES).document(uid).set({
                "empreinte": empreinte,
                "modele": "sface",
                "date": firestore.SERVER_TIMESTAMP,
            })
            champs["visageEnregistre"] = True
        else:
            sans_empreinte += 1
        db.collection(comptes.COL_UTILISATEURS).document(uid).set(champs)

        manifeste.append({
            "uid": uid, "nomLfw": nom_lfw, "email": email,
            "indexEnregistrement": i_enreg, "indexTest": i_test,
        })
        print(f"  {rang:02d}. {nom_lfw:<28} -> {uid}")

    DOSSIER_TEST.mkdir(exist_ok=True)
    chemin = DOSSIER_TEST / f"groupe_{groupe_id}.json"
    chemin.write_text(json.dumps(manifeste, indent=2, ensure_ascii=False),
                      encoding="utf-8")

    print(f"\n{len(manifeste)} étudiants importés dans le groupe {groupe_id}.")
    if len(manifeste) < nombre:
        print(f"Attention : seulement {len(manifeste)} sur {nombre} demandés "
              "(trop de photos refusées).")
    if sans_empreinte:
        print(f"{sans_empreinte} sans empreinte : visage_service.py n'est pas "
              "encore branché. Relance le script quand il sera là.")
    if refus:
        print(f"{len(refus)} personnes écartées (photo d'enregistrement refusée) ; "
              "exemples :")
        for nom_lfw, m in refus[:5]:
            print(f"  - {nom_lfw} : {m}")
    print(f"Liste écrite dans {chemin} (pour generer_video_test.py de P3).")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--test", action="store_true",
                    help="vérifie seulement les pièges LFW, sans rien écrire")
    ap.add_argument("--mesure", type=int, metavar="N",
                    help="mesure le verdict et la netteté sur N photos")
    ap.add_argument("--nombre", type=int, default=28)
    ap.add_argument("--groupe", default="g1")
    args = ap.parse_args()

    lfw = charger_lfw()
    if args.test:
        sys.exit(0 if verifier_pieges(lfw) else 1)
    if args.mesure:
        mesurer(lfw, args.mesure)
        return
    if not verifier_pieges(lfw):
        sys.exit("Corrige les points ci-dessus avant d'importer.")
    importer(lfw, args.nombre, args.groupe)


if __name__ == "__main__":
    main()