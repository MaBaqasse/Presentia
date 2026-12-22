"""Génère une vidéo de classe de test à partir de LFW (Personne 3).

Les photos sont rangées en rangées, comme des élèves assis ; la caméra
virtuelle descend lentement (balayage). Sortie : une vidéo MP4 et un fichier
groupe_test.json (qui est présent, qui est un visage inconnu) pour
evaluer.py et importer_visages.py.

Depuis backend/ :
    python scripts/generer_video_test.py
    python scripts/generer_video_test.py --absents 3 --etrangers 1 --sortie donnees_test/variante.mp4

Pour chaque personne : photo n°1 = enregistrement du compte (P2),
photo n°2 = photo dans la classe (cette vidéo).
Les images sont lues avec cv2.imread : déjà en BGR et en uint8.
"""
import argparse
import json
import random
from pathlib import Path

import cv2
import numpy as np
from sklearn.datasets import get_data_home

LARGEUR, HAUTEUR, FPS = 1280, 720, 25
MARGE = 20


def dossier_lfw() -> Path:
    d = Path(get_data_home()) / "lfw_home" / "lfw_funneled"
    if not d.is_dir():
        raise SystemExit("LFW introuvable : lancez d'abord scripts/tester_lfw.py")
    return d


def lire(chemin, cote):
    return cv2.resize(cv2.imread(str(chemin)), (cote, cote))


def tourner(img, angle):
    h, w = img.shape[:2]
    m = cv2.getRotationMatrix2D((w / 2, h / 2), angle, 1.0)
    return cv2.warpAffine(img, m, (w, h), borderValue=(200, 200, 200))


def construire_salle(sieges, colonnes, cote):
    lignes = -(-len(sieges) // colonnes)
    h = MARGE + lignes * (cote + MARGE)
    w = MARGE + colonnes * (cote + MARGE)
    H, W = max(h, HAUTEUR), max(w, LARGEUR)
    salle = np.full((H, W, 3), 200, np.uint8)
    x0 = (W - w) // 2
    for k, img in enumerate(sieges):
        ligne, col = divmod(k, colonnes)
        x = x0 + MARGE + col * (cote + MARGE)
        y = MARGE + ligne * (cote + MARGE)
        if img is None:  # siège vide : étudiant absent
            cv2.rectangle(salle, (x, y), (x + cote, y + cote), (170, 170, 170), -1)
        else:
            salle[y:y + cote, x:x + cote] = img
    return salle


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--n", type=int, default=26, help="étudiants du groupe")
    p.add_argument("--absents", type=int, default=0, help="sièges laissés vides")
    p.add_argument("--etrangers", type=int, default=0, help="visages hors groupe")
    p.add_argument("--incline", action="store_true", help="une photo inclinée")
    p.add_argument("--lumiere", type=float, default=1.0, help="0.4 = lumière faible")
    p.add_argument("--flou", type=float, default=0.0, help="secondes de flou")
    p.add_argument("--duree", type=float, default=12.0)
    p.add_argument("--cellule", type=int, default=180)
    p.add_argument("--colonnes", type=int, default=6)
    p.add_argument("--graine", type=int, default=1)
    p.add_argument("--sortie", default="donnees_test/classe_test.mp4")
    a = p.parse_args()

    gens = [d for d in sorted(dossier_lfw().iterdir())
            if d.is_dir() and len(list(d.glob("*.jpg"))) >= 2]
    random.Random(a.graine).shuffle(gens)
    groupe, etrangers = gens[:a.n], gens[a.n:a.n + a.etrangers]
    absents = set(random.Random(a.graine).sample(
        range(len(groupe)), min(a.absents, len(groupe))))

    sieges, fiche = [], []
    for i, d in enumerate(groupe):
        photos = sorted(d.glob("*.jpg"))
        present = i not in absents
        sieges.append(lire(photos[1], a.cellule) if present else None)
        fiche.append({"id": f"lfw{i + 1:03d}", "nom": d.name,
                      "photo_enregistrement": str(photos[0]),
                      "present": present, "inconnu": False})
    for j, d in enumerate(etrangers):
        sieges.append(lire(sorted(d.glob("*.jpg"))[0], a.cellule))
        fiche.append({"id": f"etranger{j + 1}", "nom": d.name,
                      "photo_enregistrement": None,
                      "present": True, "inconnu": True})
    if a.incline:
        k = next(i for i, s in enumerate(sieges) if s is not None)
        sieges[k] = tourner(sieges[k], 25)

    salle = construire_salle(sieges, a.colonnes, a.cellule)
    sortie = Path(a.sortie)
    sortie.parent.mkdir(parents=True, exist_ok=True)
    video = cv2.VideoWriter(str(sortie), cv2.VideoWriter_fourcc(*"mp4v"),
                            FPS, (LARGEUR, HAUTEUR))
    if not video.isOpened():
        raise SystemExit("Impossible de créer la vidéo.")

    total = int(a.duree * FPS)
    debut_flou = a.duree / 2
    for i in range(total):
        t = i / max(total - 1, 1)
        y = int(t * (salle.shape[0] - HAUTEUR))
        x = int(t * (salle.shape[1] - LARGEUR))
        image = salle[y:y + HAUTEUR, x:x + LARGEUR].copy()
        if a.lumiere != 1.0:
            image = np.clip(image * a.lumiere, 0, 255).astype(np.uint8)
        if a.flou > 0 and debut_flou <= i / FPS < debut_flou + a.flou:
            image = cv2.GaussianBlur(image, (41, 41), 0)
        video.write(image)
    video.release()

    contenu = json.dumps(fiche, ensure_ascii=False, indent=2)
    # Une fiche propre à chaque vidéo (pour evaluer.py) et groupe_test.json
    # (le groupe, pour importer_visages.py).
    json_sortie = sortie.with_suffix(".json")
    json_sortie.write_text(contenu, encoding="utf-8")
    sortie.with_name("groupe_test.json").write_text(contenu, encoding="utf-8")
    print(f"Vidéo : {sortie} ({a.duree:.0f} s, {len(groupe)} étudiants, "
          f"{len(absents)} absents, {len(etrangers)} étrangers)")
    print(f"Fiche : {json_sortie}")


if __name__ == "__main__":
    main()