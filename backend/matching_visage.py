"""Association un pour un, fusion et décision de l'appel par visages (P5).

Ordre obligatoire (CONTRAT_IA.md, point 3) :
  1. association un pour un, IMAGE PAR IMAGE ;
  2. puis fusion entre les images.
Ainsi, sur une image, un même visage ne peut jamais servir deux étudiants.
"""

import numpy as np
from scipy.optimize import linear_sum_assignment

from reponse_visage import construire_reponse, ligne

# Ressemblance minimale (similarité cosinus) pour qu'un visage soit associé
# à un étudiant sur une image. Valeur de départ conseillée par OpenCV pour SFace.
SEUIL_ASSOCIATION = 0.36

# Ressemblance "forte". Doit rester >= SEUIL_DOUBLON de comptes.py (0.5).
SEUIL_RECONNU = 0.5

# Nombre d'images où l'étudiant doit être vu pour être "reconnu".
IMAGES_MIN_RECONNU = 2


def _normaliser(vecteurs) -> np.ndarray:
    """Met chaque empreinte à longueur 1 (pour que le produit = la ressemblance)."""
    m = np.asarray(vecteurs, dtype=np.float64).reshape(len(vecteurs), -1)
    normes = np.linalg.norm(m, axis=1, keepdims=True)
    normes[normes == 0] = 1.0  # empreinte nulle : ressemblance 0 avec tout
    return m / normes


def associer_une_image(visages: list, ids: list, empreintes: dict):
    """Association un pour un sur UNE image.

    Renvoie (trouves, restants) :
      trouves  = {id_etudiant: ressemblance} pour les visages bien associés ;
      restants = nombre de visages de l'image qui ne correspondent à personne.
    """
    if not visages:
        return {}, 0
    if not ids:
        return {}, len(visages)

    visages_norm = _normaliser([v["empreinte"] for v in visages])
    refs_norm = _normaliser([empreintes[i] for i in ids])
    ressemblances = visages_norm @ refs_norm.T  # lignes = visages, colonnes = étudiants

    # Meilleure répartition d'ensemble : un visage -> au plus un étudiant.
    # (linear_sum_assignment minimise, donc on met un signe moins.)
    lignes, colonnes = linear_sum_assignment(-ressemblances)

    trouves = {}
    for l, c in zip(lignes, colonnes):
        if ressemblances[l, c] >= SEUIL_ASSOCIATION:
            trouves[ids[c]] = float(ressemblances[l, c])
    return trouves, len(visages) - len(trouves)


def decider(visages_par_image: list, etudiants: list, empreintes: dict) -> dict:
    """Fusionne les images et décide : reconnu / à vérifier / non reconnu / sans photo.

    visages_par_image : pour chaque image, la liste renvoyée par visages_de_image
    etudiants         : [{"id": ..., "prenom": ..., "nom": ...}, ...]
    empreintes        : {id_etudiant: empreinte} (absent = sans photo)
    """
    nb_images = len(visages_par_image)
    ids_avec_photo = [e["id"] for e in etudiants if e["id"] in empreintes]

    vues = {i: 0 for i in ids_avec_photo}          # nombre d'images où l'étudiant est vu
    meilleure = {i: 0.0 for i in ids_avec_photo}   # meilleure ressemblance obtenue
    non_identifies = 0

    # Étape 1 : image par image
    for visages in visages_par_image:
        trouves, restants = associer_une_image(visages, ids_avec_photo, empreintes)
        non_identifies = max(non_identifies, restants)  # le même intrus apparaît sur plusieurs images
        for id_etudiant, score in trouves.items():
            vues[id_etudiant] += 1
            meilleure[id_etudiant] = max(meilleure[id_etudiant], score)

    # Étape 2 : fusion et décision, un étudiant après l'autre
    lignes_reponse = []
    for e in etudiants:
        id_etudiant = e["id"]
        if id_etudiant not in empreintes:
            lignes_reponse.append(ligne(id_etudiant, "sansPhoto", None, 0, 0, nb_images))
            continue

        nb_vues = vues[id_etudiant]
        score = meilleure[id_etudiant]
        confiance = max(0, min(100, round(score * 100)))

        if nb_vues == 0:
            lignes_reponse.append(ligne(id_etudiant, "nonReconnu", "absent", confiance, 0, nb_images))
        elif nb_vues >= IMAGES_MIN_RECONNU and score >= SEUIL_RECONNU:
            lignes_reponse.append(ligne(id_etudiant, "reconnu", "present", confiance, nb_vues, nb_images))
        else:
            lignes_reponse.append(ligne(id_etudiant, "aVerifier", "present", confiance, nb_vues, nb_images))

    return construire_reponse(lignes_reponse, non_identifies, nb_images)