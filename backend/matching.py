"""Comparaison des noms transcrits avec la liste du groupe (RapidFuzz).

Entrée : le texte transcrit par Whisper, par exemple
    « Idrissi Salma, présent. Tazi Youssef, absent. Benani Omar présent. »
et la liste du groupe : [{"id": "u-etu1", "prenom": "Salma", "nom": "Idrissi"}, ...]

Sortie : une ligne par nom entendu, plus une ligne « non traité » pour chaque
étudiant jamais cité. L'enseignant valide dans l'écran de validation : rien
n'est enregistré ici.
"""

import re
import unicodedata

from rapidfuzz import fuzz

# Seuils sur 100 (valeurs de départ, à régler sur le corpus de test en S3)
SEUIL_ASSOCIATION = 80  # en dessous : aucun étudiant proposé
SEUIL_RECONNU = 90  # à partir de là (et statut entendu) : « reconnu »
ECART_AMBIGU = 5  # deux étudiants à moins de 5 points : « à vérifier »

MOTS_PRESENT = {"preson", "present", "presente", "presents", "presentes"}
MOTS_ABSENT = {"absent", "absente", "absents", "absentes"}


def normaliser(texte: str) -> str:
    """Minuscules et sans accents, pour comparer « Hélène » et « helene »."""
    decompose = unicodedata.normalize("NFD", texte)
    sans_accents = "".join(c for c in decompose if unicodedata.category(c) != "Mn")
    return sans_accents.lower().strip()


def decouper(texte: str) -> list[tuple[str, str | None]]:
    """Coupe le texte à chaque « présent » / « absent ».

    Renvoie une liste de (nom entendu, statut) ; le statut vaut "present",
    "absent" ou None si le mot-clé n'a pas été entendu.
    """
    morceaux: list[tuple[str, str | None]] = []
    courant: list[str] = []
    for mot in re.findall(r"[^\W_]+", texte):
        normal = normaliser(mot)
        if normal in MOTS_PRESENT or normal in MOTS_ABSENT:
            if courant:
                statut = "present" if normal in MOTS_PRESENT else "absent"
                morceaux.append((" ".join(courant), statut))
            courant = []
        else:
            courant.append(mot)
    if courant:
        morceaux.append((" ".join(courant), None))
    return morceaux


def associer(texte: str, groupe: list[dict]) -> list[dict]:
    """Associe chaque nom entendu à un étudiant du groupe.

    Chaque ligne a les clés de LigneAppelVocal.toMap : etudiantId, entendu,
    statut, confiance (entier de 0 à 100), etat ("reconnu", "aVerifier" ou
    "nonTraite"), methode ("vocale"), vues et nbImages (toujours None en voix).
    """
    candidats = [
        (e["id"], normaliser(f"{e.get('prenom', '')} {e.get('nom', '')}"))
        for e in groupe
    ]
    lignes: list[dict] = []
    utilises: set[str] = set()

    for entendu, statut in decouper(texte):
        cible = normaliser(entendu)
        scores = sorted(
            ((fuzz.token_sort_ratio(cible, nom), ident) for ident, nom in candidats),
            reverse=True,
        )
        meilleur, ident = scores[0] if scores else (0, None)

        if ident is None or meilleur < SEUIL_ASSOCIATION:
            etudiant, etat = None, "aVerifier"  # l'enseignant choisit l'étudiant
        else:
            etudiant = ident
            ambigu = len(scores) > 1 and meilleur - scores[1][0] < ECART_AMBIGU
            doublon = etudiant in utilises
            sur = meilleur >= SEUIL_RECONNU and statut is not None
            etat = "reconnu" if (sur and not ambigu and not doublon) else "aVerifier"
            utilises.add(etudiant)

        lignes.append(
            {
                "etudiantId": etudiant,
                "entendu": entendu,
                "statut": statut,
                "confiance": int(round(meilleur)),
                "etat": etat,
                "methode": "vocale",
                "vues": None,
                "nbImages": None,
            }
        )

    for ident, _ in candidats:
        if ident not in utilises:
            lignes.append(
                {
                    "etudiantId": ident,
                    "entendu": None,
                    "statut": None,
                    "confiance": 0,
                    "etat": "nonTraite",
                    "methode": "vocale",
                    "vues": None,
                    "nbImages": None,
                }
            )
    return lignes
