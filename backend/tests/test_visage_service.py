"""Tests de visage_service.py.

La plupart des tests remplacent le détecteur et le calcul d'empreinte par des versions simulées :
ils vérifient la LOGIQUE (codes d'erreur, règle anti-doublon, seuils, réduction des images)
sans avoir besoin des modèles YuNet et SFace.

Le dernier test charge les vrais modèles ; il est ignoré s'ils ne sont pas téléchargés.

Lancer :  cd backend && python -m pytest tests -v
"""

import os
import sys

import cv2
import numpy as np
import pytest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

import visage_service as vs  # noqa: E402


# ---------- Outils de test ----------


def png(image):
    ok, tampon = cv2.imencode(".png", image)
    assert ok
    return tampon.tobytes()


def image_nette(hauteur=300, largeur=400):
    """Image de bruit : très nette pour le Laplacien."""
    generateur = np.random.default_rng(0)
    return generateur.integers(0, 256, size=(hauteur, largeur, 3), dtype=np.uint8)


def image_unie(hauteur=300, largeur=400):
    """Image uniforme : netteté 0."""
    return np.full((hauteur, largeur, 3), 128, dtype=np.uint8)


def visage(x, y, largeur, hauteur, score=0.95):
    """Une ligne au format de YuNet : x, y, l, h, 10 repères, score."""
    ligne = np.zeros(15, dtype=np.float32)
    ligne[:4] = [x, y, largeur, hauteur]
    ligne[14] = score
    return ligne


@pytest.fixture
def simule(monkeypatch):
    """Remplace la détection et l'empreinte. Renvoie un objet pour régler les visages détectés."""

    class Simule:
        visages = []
        images_vues = []

    etat = Simule()

    def faux_detecter(image):
        etat.images_vues.append(image)
        if not etat.visages:
            return np.empty((0, 15), dtype=np.float32)
        return np.array(etat.visages, dtype=np.float32)

    monkeypatch.setattr(vs, "_detecter", faux_detecter)
    monkeypatch.setattr(vs, "_empreinte", lambda image, v: [0.1] * 128)
    etat.visages = []
    etat.images_vues = []
    return etat


# ---------- Erreurs de lecture et de taille ----------


@pytest.mark.parametrize("octets", [b"ceci n'est pas une image", b"", None])
def test_image_illisible(simule, octets):
    with pytest.raises(vs.PhotoRefusee) as erreur:
        vs.empreinte_inscription(octets)
    assert erreur.value.code == "image_illisible"


def test_image_trop_petite_avant_toute_detection(simule):
    petite = image_nette(150, 400)  # plus petit côté : 150 < 200
    with pytest.raises(vs.PhotoRefusee) as erreur:
        vs.empreinte_inscription(png(petite))
    assert erreur.value.code == "trop_petite"
    assert simule.images_vues == []  # on n'a même pas lancé la détection


def test_photo_refusee_a_un_code_un_message_et_str(simule):
    with pytest.raises(vs.PhotoRefusee) as erreur:
        vs.empreinte_inscription(b"x")
    e = erreur.value
    assert e.code == "image_illisible"
    assert e.message == vs.MESSAGES["image_illisible"]
    assert str(e) == e.message


def test_tous_les_codes_ont_un_message():
    for code in ("image_illisible", "aucun_visage", "plusieurs_visages", "trop_petite", "floue"):
        assert vs.MESSAGES[code]


# ---------- Nombre de visages et règle anti-doublon ----------


def test_aucun_visage(simule):
    with pytest.raises(vs.PhotoRefusee) as erreur:
        vs.empreinte_inscription(png(image_nette()))
    assert erreur.value.code == "aucun_visage"


def test_plusieurs_visages(simule):
    simule.visages = [visage(20, 50, 150, 150), visage(250, 50, 120, 120)]  # loin l'un de l'autre
    with pytest.raises(vs.PhotoRefusee) as erreur:
        vs.empreinte_inscription(png(image_nette()))
    assert erreur.value.code == "plusieurs_visages"


def test_meme_visage_detecte_deux_fois_compte_pour_un(simule):
    # Le 2e centre est à moins de 0,5 x la largeur du principal : c'est un doublon.
    simule.visages = [visage(100, 60, 200, 200, 0.99), visage(110, 65, 190, 195, 0.90)]
    assert len(vs.empreinte_inscription(png(image_nette()))) == 128


def test_deuxieme_visage_a_score_trop_faible_est_ignore(simule):
    simule.visages = [visage(20, 50, 150, 150, 0.99), visage(250, 50, 120, 120, 0.79)]
    assert len(vs.empreinte_inscription(png(image_nette()))) == 128


def test_deuxieme_visage_distinct_et_assez_sur_est_compte(simule):
    # centre du principal : (95, 125) ; du 2e : (310, 110) ; distance > 0,5 x 150
    simule.visages = [visage(20, 50, 150, 150, 0.99), visage(250, 50, 120, 120, 0.80)]
    with pytest.raises(vs.PhotoRefusee) as erreur:
        vs.empreinte_inscription(png(image_nette()))
    assert erreur.value.code == "plusieurs_visages"


def test_le_visage_principal_est_celui_de_meilleur_score():
    visages = np.array([visage(250, 50, 120, 120, 0.85), visage(20, 50, 150, 150, 0.99)])
    distincts = vs._visages_distincts(visages)
    assert distincts[0][14] == pytest.approx(0.99)


# ---------- Taille du visage et netteté ----------


def test_visage_trop_petit(simule):
    simule.visages = [visage(100, 100, 40, 40)]  # 40 / 400 = 10 % < 15 %
    with pytest.raises(vs.PhotoRefusee) as erreur:
        vs.empreinte_inscription(png(image_nette()))
    assert erreur.value.code == "trop_petite"


def test_visage_a_la_limite_est_accepte(simule):
    simule.visages = [visage(100, 60, 62, 62)]  # 62 / 400 = 15,5 %
    assert len(vs.empreinte_inscription(png(image_nette()))) == 128


def test_photo_floue(simule):
    simule.visages = [visage(100, 60, 200, 200)]
    with pytest.raises(vs.PhotoRefusee) as erreur:
        vs.empreinte_inscription(png(image_unie()))
    assert erreur.value.code == "floue"


def test_seuil_nettete_abaisse_accepte_une_photo_floue_par_defaut(simule):
    simule.visages = [visage(100, 60, 200, 200)]
    octets = png(image_unie())  # netteté 0

    with pytest.raises(vs.PhotoRefusee) as erreur:
        vs.empreinte_inscription(octets)
    assert erreur.value.code == "floue"

    assert len(vs.empreinte_inscription(octets, seuil_nettete=0)) == 128


def test_seuil_nettete_ne_change_pas_les_autres_refus(simule):
    # Même avec un seuil à 0, plusieurs visages et visage trop petit restent refusés.
    simule.visages = [visage(20, 50, 150, 150), visage(250, 50, 120, 120)]
    with pytest.raises(vs.PhotoRefusee) as erreur:
        vs.empreinte_inscription(png(image_nette()), seuil_nettete=0)
    assert erreur.value.code == "plusieurs_visages"

    simule.visages = [visage(100, 100, 40, 40)]  # 10 % de la largeur
    with pytest.raises(vs.PhotoRefusee) as erreur:
        vs.empreinte_inscription(png(image_nette()), seuil_nettete=0)
    assert erreur.value.code == "trop_petite"

    simule.visages = []
    with pytest.raises(vs.PhotoRefusee) as erreur:
        vs.empreinte_inscription(png(image_nette()), seuil_nettete=0)
    assert erreur.value.code == "aucun_visage"


def test_plusieurs_visages_passe_avant_trop_petite(simule):
    simule.visages = [visage(10, 10, 30, 30), visage(300, 200, 30, 30)]
    with pytest.raises(vs.PhotoRefusee) as erreur:
        vs.empreinte_inscription(png(image_nette()))
    assert erreur.value.code == "plusieurs_visages"


def test_nettete_distingue_flou_et_net():
    nette = image_nette(200, 200)
    floue = cv2.GaussianBlur(nette, (0, 0), 6)
    boite = [0, 0, 200, 200]
    assert vs.nettete_visage(nette, boite) > vs.SEUIL_NETTETE
    assert vs.nettete_visage(floue, boite) < vs.SEUIL_NETTETE


def test_boite_hors_image_ne_plante_pas():
    assert vs.nettete_visage(image_nette(100, 100), [500, 500, 50, 50]) == 0.0


# ---------- Cas accepté ----------


def test_photo_valide_renvoie_une_empreinte_de_128_nombres(simule):
    simule.visages = [visage(100, 60, 200, 200)]
    empreinte = vs.empreinte_inscription(png(image_nette()))
    assert isinstance(empreinte, list) and len(empreinte) == 128
    assert all(isinstance(v, float) for v in empreinte)


def test_image_reduite_a_640_avant_la_detection_sans_agrandir(simule):
    simule.visages = [visage(200, 100, 300, 300)]
    vs.empreinte_inscription(png(image_nette(960, 1280)))
    assert max(simule.images_vues[-1].shape[:2]) == vs.TAILLE_MAX

    simule.images_vues.clear()
    simule.visages = [visage(100, 60, 200, 200)]
    vs.empreinte_inscription(png(image_nette(300, 400)))
    assert simule.images_vues[-1].shape[:2] == (300, 400)  # pas agrandie


def test_mesurer_photo_donne_les_mesures_meme_si_refusee(simule):
    simule.visages = [visage(100, 60, 200, 200)]
    mesures = vs.mesurer_photo(png(image_unie()))
    assert mesures["verdict"] == "floue"
    assert mesures["nb_visages"] == 1
    assert mesures["largeur_relative"] == pytest.approx(0.5)
    assert mesures["nettete"] == pytest.approx(0.0)


# ---------- Images de la classe ----------


def test_visages_de_image_renvoie_les_boites_dans_les_coordonnees_d_origine(simule):
    grande = np.zeros((2000, 3000, 3), dtype=np.uint8)  # réduite à 1920 de large (x 0,64)
    simule.visages = [visage(192, 96, 96, 96, 0.97)]
    resultat = vs.visages_de_image(grande)
    assert max(simule.images_vues[-1].shape[:2]) == vs.TAILLE_MAX_CLASSE
    assert resultat[0]["boite"] == [300, 150, 150, 150]
    assert resultat[0]["score"] == pytest.approx(0.97, abs=1e-6)
    assert len(resultat[0]["empreinte"]) == 128


def test_visages_de_image_sans_visage(simule):
    assert vs.visages_de_image(np.zeros((300, 400, 3), dtype=np.uint8)) == []


@pytest.mark.parametrize(
    "image",
    [None, np.zeros((10, 10), dtype=np.uint8), np.zeros((10, 10, 3), dtype=np.float32)],
)
def test_visages_de_image_refuse_un_mauvais_format(simule, image):
    with pytest.raises(ValueError):
        vs.visages_de_image(image)


# ---------- Utilitaires ----------


def test_ressemblance_cosinus():
    assert vs.ressemblance([1, 0, 0], [1, 0, 0]) == pytest.approx(1.0)
    assert vs.ressemblance([1, 0, 0], [0, 1, 0]) == pytest.approx(0.0)
    assert vs.ressemblance([1, 2, 3], [2, 4, 6]) == pytest.approx(1.0)  # même direction
    assert vs.ressemblance([0, 0, 0], [1, 2, 3]) == 0.0


def test_bgr_uint8_convertit_une_image_lfw():
    rgb = np.zeros((2, 2, 3), dtype=np.float32)
    rgb[:, :] = [1.0, 0.0, 0.0]  # rouge, échelle 0..1 comme scikit-learn
    bgr = vs.bgr_uint8(rgb)
    assert bgr.dtype == np.uint8
    assert tuple(bgr[0, 0]) == (0, 0, 255)  # en BGR, le rouge est (0, 0, 255)


def test_bgr_uint8_garde_une_image_uint8_et_inverse_les_canaux():
    rgb = np.zeros((1, 1, 3), dtype=np.uint8)
    rgb[0, 0] = [10, 20, 30]
    assert tuple(vs.bgr_uint8(rgb)[0, 0]) == (30, 20, 10)


# ---------- Vrais modèles (ignoré s'ils ne sont pas téléchargés) ----------

MODELES_PRESENTS = all(
    os.path.isfile(os.path.join(vs.DOSSIER_MODELES, f)) for f in (vs.FICHIER_YUNET, vs.FICHIER_SFACE)
)


@pytest.mark.skipif(not MODELES_PRESENTS, reason="modèles non téléchargés (scripts/telecharger_modeles.py)")
def test_vrais_modeles_se_chargent_et_ne_trouvent_rien_sur_une_image_vide():
    assert vs.visages_de_image(np.zeros((480, 640, 3), dtype=np.uint8)) == []
    with pytest.raises(vs.PhotoRefusee) as erreur:
        vs.empreinte_inscription(png(np.full((300, 400, 3), 200, dtype=np.uint8)))
    assert erreur.value.code == "aucun_visage"


# ---------- Détection par morceaux ----------


def test_morceaux_ramenent_les_boites_dans_l_image_entiere(monkeypatch):
    appels = []

    def faux(image, score_min=None):
        appels.append(image.shape[:2])
        if len(appels) == 1:  # image entière : rien
            return np.empty((0, 15), dtype=np.float32)
        return np.array([visage(10, 20, 50, 50)], dtype=np.float32)  # un visage dans chaque morceau

    monkeypatch.setattr(vs, "_detecter", faux)
    resultat = vs._detecter_morceaux(np.zeros((400, 800, 3), dtype=np.uint8), None, 2, 1)
    xs = sorted(float(v[0]) for v in resultat)
    assert xs == pytest.approx([10, 330])  # le 2e morceau commence à x = 320
    assert all(float(v[1]) == pytest.approx(20) for v in resultat)


def test_fusion_garde_le_meilleur_score_et_les_boites_incluses():
    visages = np.array(
        [
            visage(100, 100, 100, 100, 0.95),
            visage(105, 102, 98, 100, 0.85),   # même visage
            visage(100, 100, 40, 100, 0.70),   # visage coupé par un morceau, inclus dans le premier
            visage(400, 100, 100, 100, 0.90),  # autre visage
        ]
    )
    gardes = vs._fusion_nms(visages)
    assert len(gardes) == 2
    assert sorted(float(v[14]) for v in gardes) == pytest.approx([0.90, 0.95])


def test_score_de_la_classe_ne_touche_pas_l_inscription(monkeypatch):
    recus = []

    def faux(image, score_min=None):
        recus.append(score_min)
        return np.empty((0, 15), dtype=np.float32)

    monkeypatch.setattr(vs, "_detecter", faux)
    vs.visages_de_image(np.zeros((300, 400, 3), dtype=np.uint8), score_min=0.6)
    assert recus == [0.6]

    recus.clear()
    vs.visages_de_image(np.zeros((300, 400, 3), dtype=np.uint8))
    assert recus == [None]  # réglage par défaut : appel identique à avant