import os
import re
import sys

import pytest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

import reponse_visage as rv  # noqa: E402

DART = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "lib", "models", "ligne_appel_vocal.dart")


def exemple():
    return rv.construire_reponse(
        [
            rv.ligne("a", "reconnu", "present", 96, 4, 4),
            rv.ligne("b", "nonReconnu", "absent", 0, 0, 4),
            rv.ligne("c", "aVerifier", "present", 71, 1, 4),
            rv.ligne("d", "sansPhoto", None, 0, None, 4),
        ],
        visages_non_identifies=2,
        nb_images=4,
    )


@pytest.mark.skipif(not os.path.isfile(DART), reason="lib/ absent (test lancé hors du dépôt complet)")
def test_cles_identiques_a_tomap_de_flutter():
    with open(DART, encoding="utf-8") as f:
        texte = f.read()
    bloc = texte.split("toMap()")[1].split("factory")[0]
    assert set(re.findall(r"'(\w+)':", bloc)) == set(rv.CLES_LIGNE)


def test_reponse_exemple_valide():
    rep = exemple()
    assert set(rep) == {"lignes", "visagesNonIdentifies", "nbImages"}
    assert all(set(l) == set(rv.CLES_LIGNE) for l in rep["lignes"])


@pytest.mark.parametrize(
    "modifier",
    [
        lambda r: r["lignes"][0].pop("vues"),
        lambda r: r["lignes"][0].update(statut="annulee"),
        lambda r: r["lignes"][0].update(etat="inconnu"),
        lambda r: r["lignes"][0].update(confiance=120),
        lambda r: r["lignes"][0].update(confiance=0.96),
        lambda r: r["lignes"][3].update(statut="absent"),  # sansPhoto sans statut
        lambda r: r.pop("nbImages"),
    ],
)
def test_reponse_invalide_est_refusee(modifier):
    rep = exemple()
    modifier(rep)
    with pytest.raises(ValueError):
        rv.valider_reponse(rep)