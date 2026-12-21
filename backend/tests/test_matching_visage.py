"""Tests de matching_visage.py (P5), sans modèle ni vidéo."""

from matching_visage import (
    IMAGES_MIN_RECONNU,
    SEUIL_RECONNU,
    associer_une_image,
    decider,
)

SALMA = [1.0, 0.0, 0.0]
NOUR = [0.8, 0.6, 0.0]    # ressemble à Salma : 0,8
OMAR = [0.0, 0.0, 1.0]    # très différent des deux autres

ETUDIANTS = [
    {"id": "salma", "prenom": "Salma", "nom": "Idrissi"},
    {"id": "nour", "prenom": "Nour", "nom": "Alaoui"},
    {"id": "omar", "prenom": "Omar", "nom": "Bennani"},
]
EMPREINTES = {"salma": SALMA, "nour": NOUR, "omar": OMAR}


def visage(empreinte):
    return {"boite": [0, 0, 10, 10], "score": 0.9, "empreinte": empreinte}


def par_id(reponse):
    return {l["etudiantId"]: l for l in reponse["lignes"]}


def test_un_visage_ne_sert_qu_a_un_seul_etudiant():
    # Un seul visage, qui ressemble à Salma (1,0) ET à Nour (0,8).
    trouves, restants = associer_une_image([visage(SALMA)], ["salma", "nour"], EMPREINTES)
    assert list(trouves) == ["salma"]
    assert restants == 0


def test_decider_reconnu_sur_plusieurs_images():
    images = [[visage(SALMA)] for _ in range(4)]
    lignes = par_id(decider(images, ETUDIANTS, EMPREINTES))
    assert lignes["salma"]["etat"] == "reconnu"
    assert lignes["salma"]["statut"] == "present"
    assert lignes["salma"]["vues"] == 4
    # Nour ne peut pas être reconnue grâce au visage de Salma
    assert lignes["nour"]["etat"] == "nonReconnu"
    assert lignes["nour"]["statut"] == "absent"


def test_vu_sur_une_seule_image_est_a_verifier():
    images = [[visage(SALMA)], [], [], []]
    ligne_salma = par_id(decider(images, ETUDIANTS, EMPREINTES))["salma"]
    assert ligne_salma["etat"] == "aVerifier"
    assert ligne_salma["statut"] == "present"
    assert ligne_salma["vues"] == 1


def test_ressemblance_moyenne_est_a_verifier():
    visage_moyen = [0.45, 0.893, 0.0]  # ressemblance d'environ 0,45 avec Salma
    images = [[visage(visage_moyen)] for _ in range(3)]
    ligne_salma = par_id(decider(images, ETUDIANTS, {"salma": SALMA}))["salma"]
    assert ligne_salma["vues"] == 3
    assert ligne_salma["etat"] == "aVerifier"


def test_etudiant_sans_photo():
    empreintes = {"salma": SALMA, "nour": NOUR}  # Omar n'a pas de photo
    images = [[visage(SALMA)] for _ in range(2)]
    ligne_omar = par_id(decider(images, ETUDIANTS, empreintes))["omar"]
    assert ligne_omar["etat"] == "sansPhoto"
    assert ligne_omar["statut"] is None


def test_visage_inconnu_est_compte():
    intrus = [0.0, 1.0, 0.0]  # ne ressemble à personne du groupe
    images = [[visage(SALMA), visage(intrus)] for _ in range(2)]
    reponse = decider(images, ETUDIANTS, {"salma": SALMA})
    assert reponse["visagesNonIdentifies"] == 1


def test_les_seuils_respectent_le_contrat():
    assert SEUIL_RECONNU >= 0.5          # SEUIL_DOUBLON de comptes.py
    assert IMAGES_MIN_RECONNU >= 2