"""Format de la réponse de POST /appel-visage (CONTRAT_IA.md, point 4).

Les clés d'une ligne sont EXACTEMENT celles de LigneAppelVocal.toMap() côté Flutter.
"""

CLES_REPONSE = ("lignes", "visagesNonIdentifies", "nbImages")
CLES_LIGNE = ("etudiantId", "entendu", "statut", "confiance", "etat", "methode", "vues", "nbImages")
STATUTS = (None, "present", "absent")
ETATS = ("reconnu", "aVerifier", "nonReconnu", "sansPhoto")


def _entier(valeur) -> bool:
    return isinstance(valeur, int) and not isinstance(valeur, bool)


def ligne(etudiant_id, etat, statut=None, confiance=0, vues=None, nb_images=None) -> dict:
    """Une ligne de la réponse, avec toutes les clés attendues par Flutter."""
    return {
        "etudiantId": etudiant_id,
        "entendu": None,  # réservé à la voix
        "statut": statut,
        "confiance": int(confiance),
        "etat": etat,
        "methode": "visage",
        "vues": vues,
        "nbImages": nb_images,
    }


def valider_reponse(reponse) -> None:
    """Lève ValueError (message lisible) si la réponse ne respecte pas le contrat."""
    if not isinstance(reponse, dict) or set(reponse) != set(CLES_REPONSE):
        raise ValueError(f"clés attendues : {CLES_REPONSE}")
    if not _entier(reponse["visagesNonIdentifies"]) or reponse["visagesNonIdentifies"] < 0:
        raise ValueError("visagesNonIdentifies doit être un entier >= 0")
    if not _entier(reponse["nbImages"]) or reponse["nbImages"] < 1:
        raise ValueError("nbImages doit être un entier >= 1")
    if not isinstance(reponse["lignes"], list):
        raise ValueError("lignes doit être une liste")

    for i, l in enumerate(reponse["lignes"]):
        if not isinstance(l, dict) or set(l) != set(CLES_LIGNE):
            raise ValueError(f"ligne {i} : clés attendues {CLES_LIGNE}")
        if not isinstance(l["etudiantId"], str) or not l["etudiantId"]:
            raise ValueError(f"ligne {i} : etudiantId doit être une chaîne non vide")
        if l["statut"] not in STATUTS:
            raise ValueError(f"ligne {i} : statut invalide : {l['statut']!r}")
        if l["etat"] not in ETATS:
            raise ValueError(f"ligne {i} : etat invalide : {l['etat']!r}")
        if l["methode"] != "visage":
            raise ValueError(f"ligne {i} : methode doit valoir 'visage'")
        if not _entier(l["confiance"]) or not 0 <= l["confiance"] <= 100:
            raise ValueError(f"ligne {i} : confiance doit être un entier de 0 à 100")
        for cle in ("vues", "nbImages"):
            if l[cle] is not None and not _entier(l[cle]):
                raise ValueError(f"ligne {i} : {cle} doit être un entier ou null")
        if l["etat"] == "sansPhoto" and l["statut"] is not None:
            raise ValueError(f"ligne {i} : une ligne sansPhoto n'a pas de statut")


def construire_reponse(lignes: list, visages_non_identifies: int, nb_images: int) -> dict:
    reponse = {
        "lignes": lignes,
        "visagesNonIdentifies": visages_non_identifies,
        "nbImages": nb_images,
    }
    valider_reponse(reponse)
    return reponse