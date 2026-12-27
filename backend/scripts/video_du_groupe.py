"""Vidéo de test construite avec les étudiants réellement inscrits (Personne 3).

Depuis backend/ :
    python scripts/video_du_groupe.py
Sortie : donnees_test/groupe_reel.mp4 et groupe_reel.json.
"""
import argparse
import json
import random
import sys
from pathlib import Path

import cv2

from generer_video_test import FPS, HAUTEUR, LARGEUR, construire_salle, dossier_lfw, lire

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from auth_firebase import _db  # noqa: E402


def cle(nom):
    """Compare les noms sans tenir compte de l'ordre prénom / nom."""
    return tuple(sorted(nom.replace("_", " ").lower().split()))


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--groupe", default="g1")
    p.add_argument("--absents", type=int, default=5)
    a = p.parse_args()

    dossiers = {cle(d.name): d for d in dossier_lfw().iterdir() if d.is_dir()}
    etudiants = []
    for doc in _db().collection("utilisateurs").where("groupeId", "==", a.groupe).stream():
        u = doc.to_dict()
        if u.get("role") != "etudiant" or not u.get("visageEnregistre"):
            continue
        nom = f"{u.get('prenom', '')} {u.get('nom', '')}".strip()
        d = dossiers.get(cle(nom))
        if d and len(list(d.glob("*.jpg"))) >= 2:
            etudiants.append((nom, d))
        else:
            print("Pas de photo LFW pour :", nom)
    if not etudiants:
        raise SystemExit("Aucun étudiant du groupe trouvé dans LFW.")

    etudiants.sort()
    absents = set(random.Random(1).sample(range(len(etudiants)),
                                          min(a.absents, len(etudiants))))
    sieges, fiche = [], []
    for i, (nom, d) in enumerate(etudiants):
        present = i not in absents
        # La 2e photo : différente de celle utilisée à l'inscription.
        sieges.append(lire(sorted(d.glob("*.jpg"))[1], 180) if present else None)
        fiche.append({"nom": nom, "present": present})

    salle = construire_salle(sieges, 6, 180)
    sortie = Path("donnees_test/groupe_reel.mp4")
    sortie.parent.mkdir(parents=True, exist_ok=True)
    video = cv2.VideoWriter(str(sortie), cv2.VideoWriter_fourcc(*"mp4v"),
                            FPS, (LARGEUR, HAUTEUR))
    total = 12 * FPS
    for i in range(total):
        t = i / (total - 1)
        y = int(t * (salle.shape[0] - HAUTEUR))
        x = int(t * (salle.shape[1] - LARGEUR))
        video.write(salle[y:y + HAUTEUR, x:x + LARGEUR])
    video.release()
    sortie.with_suffix(".json").write_text(
        json.dumps(fiche, ensure_ascii=False, indent=2), encoding="utf-8")

    print(f"Vidéo : {sortie} ({len(etudiants)} étudiants, {len(absents)} absents)")
    print("Absents :", ", ".join(f["nom"] for f in fiche if not f["present"]))


if __name__ == "__main__":
    main()