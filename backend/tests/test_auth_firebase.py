import os
import sys

import pytest
from fastapi import HTTPException

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

import auth_firebase as af  # noqa: E402


@pytest.fixture
def faux(monkeypatch):
    monkeypatch.delenv("PRESENTIA_SANS_AUTH", raising=False)
    monkeypatch.setattr(af, "_db", lambda: None)
    monkeypatch.setattr(af.auth, "verify_id_token", lambda jeton: {"uid": "u1"})

    def regler(profil):
        monkeypatch.setattr(af, "_profil", lambda uid: profil)

    return regler


def test_sans_en_tete_401():
    with pytest.raises(HTTPException) as e:
        af.enseignant_requis(None)
    assert e.value.status_code == 401


def test_jeton_invalide_401(faux, monkeypatch):
    def refuse(jeton):
        raise ValueError("jeton faux")

    monkeypatch.setattr(af.auth, "verify_id_token", refuse)
    with pytest.raises(HTTPException) as e:
        af.enseignant_requis("Bearer x")
    assert e.value.status_code == 401


def test_enseignant_autorise(faux):
    faux({"role": "enseignant", "actif": True})
    assert af.enseignant_requis("Bearer x") == "u1"


@pytest.mark.parametrize(
    "profil",
    [
        {"role": "etudiant", "actif": True},
        {"role": "admin", "actif": True},  # admin refusé sur une route enseignant
        {"role": "enseignant", "actif": False},
        None,
    ],
)
def test_refus_403(faux, profil):
    faux(profil)
    with pytest.raises(HTTPException) as e:
        af.enseignant_requis("Bearer x")
    assert e.value.status_code == 403


def test_admin_requis_accepte_admin(faux):
    faux({"role": "admin", "actif": True})
    assert af.admin_requis("Bearer x") == "u1"