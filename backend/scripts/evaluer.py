"""Évaluation de la reconnaissance des visages (Personne 3).

Refait la chaîne du serveur (segmentation, détection, empreintes, meilleure
ressemblance) sur des vidéos générées par generer_video_test.py, puis compare
avec la fiche JSON de chaque vidéo (qui est présent, absent, étranger).
Pas besoin du serveur ni de compte Firebase.

Depuis backend/ (environnement activé, modèles téléchargés) :
    python scripts/evaluer.py donnees_test/classe_test.mp4
    python scripts/evaluer.py donnees_test/*.mp4 --nb 3
Chaque vidéo doit avoir sa fiche à côté (classe_test.mp4 -> classe_test.json).

Résultat : pour chaque seuil de ressemblance, le nombre d'étudiants présents
reconnus, de visages manqués (présent non reconnu) et de faux positifs (absent
reconnu), plus de quoi choisir SEUIL_DOUBLON et le seuil « reconnu ».
"""
import argparse
import json
import statistics
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from extraction_images import ErreurVideo, extraire_images  # noqa: E402
from visage_service import (  # noqa: E402
    PhotoRefusee,
    empreinte_inscription,
    ressemblance,
    visages_de_image,
)

SEUILS = [0.20, 0.25, 0.30, 0.36, 0.40, 0.45, 0.50, 0.55]
_cache_empreintes: dict = {}


_refus: dict = {}


def empreintes_du_groupe(fiche, seuil_nettete):
    """Empreinte de la photo d'enregistrement de chaque étudiant (mise en cache)."""
    for p in fiche:
        chemin = p.get("photo_enregistrement")
        cle = p["nom"]  # nom LFW : unique, contrairement à lfwNNN
        if not chemin or cle in _cache_empreintes or cle in _refus:
            continue
        try:
            _cache_empreintes[cle] = empreinte_inscription(
                Path(chemin).read_bytes(), seuil_nettete=seuil_nettete)
        except PhotoRefusee as e:
            _refus[cle] = e.code


def scores_de_la_video(chemin, noms, nb_images):
    """noms : {id de la fiche: nom LFW}. Pour chaque étudiant : meilleure
    ressemblance sur chaque image."""
    images = extraire_images(str(chemin), nb_images)
    par_image = [visages_de_image(i["image"]) for i in images]
    return {
        id_: [max((ressemblance(_cache_empreintes[nom], v["empreinte"])
                   for v in visages), default=0.0) for visages in par_image]
        for id_, nom in noms.items()
    }


def mesurer(donnees, seuil, vues_min):
    ok = manques = faux = rejets = 0
    for scores, verite in donnees:
        for id_, s in scores.items():
            reconnu = sum(1 for x in s if x >= seuil) >= vues_min
            if verite[id_]:
                ok += reconnu
                manques += not reconnu
            else:
                faux += reconnu
                rejets += not reconnu
    return ok, manques, faux, rejets


def main():
    p = argparse.ArgumentParser()
    p.add_argument("videos", nargs="+")
    p.add_argument("--nb", type=int, default=4, help="images par vidéo (3 ou 4)")
    p.add_argument("--seuil-nettete", type=float, default=25.0,
                   help="netteté minimale des photos d'enregistrement (LFW : ~25)")
    p.add_argument("--vues-min", type=int, default=1,
                   help="images où l'étudiant doit être reconnu")
    a = p.parse_args()

    donnees, genuines, imposteurs = [], [], []
    for video in a.videos:
        fiche_chemin = Path(video).with_suffix(".json")
        if not fiche_chemin.is_file():
            print(f"[ignorée] {video} : fiche {fiche_chemin.name} introuvable")
            continue
        fiche = json.loads(fiche_chemin.read_text(encoding="utf-8"))
        empreintes_du_groupe(fiche, a.seuil_nettete)
        verite = {x["id"]: x["present"] for x in fiche
                  if not x["inconnu"] and x["nom"] in _cache_empreintes}
        noms = {x["id"]: x["nom"] for x in fiche if x["id"] in verite}
        try:
            scores = scores_de_la_video(video, noms, a.nb)
        except ErreurVideo as e:
            print(f"[vidéo refusée] {video} : {e}")
            continue
        donnees.append((scores, verite))
        for id_, s in scores.items():
            (genuines if verite[id_] else imposteurs).append(max(s))
        etrangers = sum(1 for x in fiche if x["inconnu"])
        print(f"{Path(video).name} : {sum(verite.values())} présents, "
              f"{len(verite) - sum(verite.values())} absents, {etrangers} étranger(s)")

    if not donnees:
        sys.exit("Aucune vidéo évaluée.")

    codes = {}
    for code in _refus.values():
        codes[code] = codes.get(code, 0) + 1
    print(f"\nPhotos d'enregistrement : {len(_cache_empreintes)} acceptées, "
          f"{len(_refus)} refusées {codes or ''}")
    print(f"\n{'seuil':>6} | {'reconnus':>8} | {'manqués':>7} | "
          f"{'faux positifs':>13} | {'absents rejetés':>15}")
    for seuil in SEUILS:
        ok, manques, faux, rejets = mesurer(donnees, seuil, a.vues_min)
        print(f"{seuil:>6.2f} | {ok:>8} | {manques:>7} | {faux:>13} | {rejets:>15}")

    print("\nRessemblance maximale par étudiant :")
    if genuines:
        print(f"  présents (n={len(genuines)}) : min {min(genuines):.2f}, "
              f"médiane {statistics.median(genuines):.2f}")
    if imposteurs:
        print(f"  absents  (n={len(imposteurs)}) : max {max(imposteurs):.2f}, "
              f"médiane {statistics.median(imposteurs):.2f}")
    if genuines and imposteurs:
        bas, haut = max(imposteurs), min(genuines)
        if haut > bas:
            print(f"  -> une séparation parfaite existe : seuil conseillé entre "
                  f"{bas:.2f} et {haut:.2f} (milieu {((bas + haut) / 2):.2f}).")
        else:
            print("  -> chevauchement : aucun seuil ne sépare tout le monde, "
                  "la validation par l'enseignant reste indispensable.")


if __name__ == "__main__":
    main()