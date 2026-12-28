"""Tests de /appel-vocal : Whisper est remplacé par un faux texte (rapide)."""

import json

import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient

import routes_vocal
from auth_firebase import enseignant_requis
from reponse_visage import CLES_LIGNE
from whisper_service import AudioInvalide

GROUPE = [
    {"id": "u1", "prenom": "Salma", "nom": "Idrissi"},
    {"id": "u2", "prenom": "Youssef", "nom": "Tazi"},
]
FICHIER = {"audio": ("appel.wav", b"faux audio", "audio/wav")}


def _app(avec_enseignant: bool = True) -> TestClient:
    app = FastAPI()
    app.include_router(routes_vocal.router)
    if avec_enseignant:
        app.dependency_overrides[enseignant_requis] = lambda: "uid-test"
    return TestClient(app)


@pytest.fixture
def texte_entendu(monkeypatch):
    monkeypatch.setattr(routes_vocal, "transcrire", lambda octets, noms=None: "Idrissi Salma, présent.")


def test_reponse_normale(texte_entendu):
    r = _app().post("/appel-vocal", files=FICHIER, data={"groupe": json.dumps(GROUPE)})
    assert r.status_code == 200
    corps = r.json()
    par_id = {l["etudiantId"]: l for l in corps["lignes"]}
    assert par_id["u1"]["etat"] == "reconnu" and par_id["u1"]["statut"] == "present"
    assert par_id["u2"]["etat"] == "nonTraite"


def test_les_lignes_ont_les_cles_du_contrat(texte_entendu):
    r = _app().post("/appel-vocal", files=FICHIER, data={"groupe": json.dumps(GROUPE)})
    for ligne in r.json()["lignes"]:
        assert set(ligne) == set(CLES_LIGNE)


@pytest.mark.parametrize("groupe", ["pas du json", '{"id": "u1"}', '[{"prenom": "Salma"}]'])
def test_groupe_illisible_donne_422(texte_entendu, groupe):
    r = _app().post("/appel-vocal", files=FICHIER, data={"groupe": groupe})
    assert r.status_code == 422


def test_audio_invalide_donne_422(monkeypatch):
    def refuser(octets, noms=None):
        raise AudioInvalide("Fichier audio illisible : envoyez un fichier WAV.")

    monkeypatch.setattr(routes_vocal, "transcrire", refuser)
    r = _app().post("/appel-vocal", files=FICHIER, data={"groupe": json.dumps(GROUPE)})
    assert r.status_code == 422


def test_panne_de_whisper_donne_500(monkeypatch):
    def planter(octets, noms=None):
        raise RuntimeError("modèle absent")

    monkeypatch.setattr(routes_vocal, "transcrire", planter)
    r = _app().post("/appel-vocal", files=FICHIER, data={"groupe": json.dumps(GROUPE)})
    assert r.status_code == 500


def test_audio_trop_lourd_donne_413(monkeypatch, texte_entendu):
    monkeypatch.setattr(routes_vocal, "TAILLE_MAX", 5)
    r = _app().post("/appel-vocal", files=FICHIER, data={"groupe": json.dumps(GROUPE)})
    assert r.status_code == 413


def test_sans_jeton_la_route_est_refusee():
    r = _app(avec_enseignant=False).post(
        "/appel-vocal", files=FICHIER, data={"groupe": json.dumps(GROUPE)}
    )
    assert r.status_code in (401, 403)