"""Tests du volet vocal (P4) : ne chargent pas Whisper, donc rapides."""

import io
import wave

import numpy as np
import pytest

from matching import associer, decouper, normaliser
from whisper_service import AudioInvalide, lire_wav

GROUPE = [
    {"id": "u1", "prenom": "Salma", "nom": "Idrissi"},
    {"id": "u2", "prenom": "Youssef", "nom": "Tazi"},
    {"id": "u3", "prenom": "Omar", "nom": "Bennani"},
    {"id": "u4", "prenom": "Adam", "nom": "Chraibi"},
]


def _par_etudiant(lignes):
    return {l["etudiantId"]: l for l in lignes if l["etudiantId"]}


def test_normaliser_retire_accents_et_majuscules():
    assert normaliser("  Hélène ÉLOI ") == "helene eloi"


def test_decouper_a_chaque_mot_cle():
    texte = "Idrissi Salma, présent. Tazi Youssef, absent."
    assert decouper(texte) == [("Idrissi Salma", "present"), ("Tazi Youssef", "absent")]


def test_decouper_sans_mot_cle_final():
    assert decouper("Tazi Youssef") == [("Tazi Youssef", None)]


def test_noms_exacts_sont_reconnus_et_l_ordre_n_importe_pas():
    lignes = associer("Idrissi Salma présent. Youssef Tazi absent.", GROUPE)
    par_id = _par_etudiant(lignes)
    assert par_id["u1"]["etat"] == "reconnu" and par_id["u1"]["statut"] == "present"
    assert par_id["u2"]["etat"] == "reconnu" and par_id["u2"]["statut"] == "absent"


def test_nom_approximatif_trouve_le_bon_etudiant():
    lignes = associer("Benani Omar présent", GROUPE)
    assert lignes[0]["etudiantId"] == "u3"


def test_etudiant_jamais_cite_est_non_traite():
    lignes = associer("Idrissi Salma présent", GROUPE)
    par_id = _par_etudiant(lignes)
    assert par_id["u4"]["etat"] == "nonTraite"
    assert par_id["u4"]["statut"] is None


def test_nom_inconnu_est_a_verifier_sans_etudiant():
    lignes = associer("Zzzz Qqqq présent", GROUPE)
    assert lignes[0]["etudiantId"] is None
    assert lignes[0]["etat"] == "aVerifier"
    assert lignes[0]["entendu"] == "Zzzz Qqqq"


def test_statut_non_entendu_est_a_verifier():
    lignes = associer("Idrissi Salma", GROUPE)
    assert lignes[0]["etudiantId"] == "u1"
    assert lignes[0]["etat"] == "aVerifier"


def test_meme_etudiant_cite_deux_fois_est_a_verifier():
    lignes = associer("Idrissi Salma présent. Idrissi Salma absent.", GROUPE)
    assert lignes[0]["etat"] == "reconnu"
    assert lignes[1]["etat"] == "aVerifier"


def test_cles_d_une_ligne():
    ligne = associer("Idrissi Salma présent", GROUPE)[0]
    assert set(ligne) == {
        "etudiantId", "entendu", "statut", "confiance", "etat", "methode", "vues", "nbImages",
    }
    assert isinstance(ligne["confiance"], int) and 0 <= ligne["confiance"] <= 100


def _wav(frequence=16000, canaux=1, secondes=1.0, largeur=2):
    tampon = io.BytesIO()
    with wave.open(tampon, "wb") as w:
        w.setnchannels(canaux)
        w.setsampwidth(largeur)
        w.setframerate(frequence)
        nb = int(frequence * secondes)
        w.writeframes(np.zeros(nb * canaux, dtype="<i2").tobytes())
    return tampon.getvalue()


def test_wav_16k_mono_est_lu():
    audio = lire_wav(_wav())
    assert audio.dtype == np.float32 and len(audio) == 16000


def test_wav_stereo_44k_est_converti_en_mono_16k():
    audio = lire_wav(_wav(frequence=44100, canaux=2))
    assert audio.ndim == 1
    assert abs(len(audio) - 16000) <= 1


def test_fichier_qui_n_est_pas_un_wav_est_refuse():
    with pytest.raises(AudioInvalide):
        lire_wav(b"ceci n'est pas un wav")


def test_audio_trop_long_est_refuse():
    with pytest.raises(AudioInvalide):
        lire_wav(_wav(frequence=8000, secondes=181))
