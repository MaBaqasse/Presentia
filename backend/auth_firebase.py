"""Vérification du jeton Firebase et du rôle, partagée par les routes du serveur.

Même logique que admin_requis de comptes.py (P2), avec en plus : rôles au choix et refus des comptes désactivés.
"""

import os

import firebase_admin
from fastapi import Header, HTTPException
from firebase_admin import auth, credentials, firestore

CLE = os.environ.get("FIREBASE_CLE", "cle-firebase.json")
COL_UTILISATEURS = "utilisateurs"


def _db():
    """Initialise Firebase au premier besoin."""
    if not firebase_admin._apps:
        firebase_admin.initialize_app(credentials.Certificate(CLE))
    return firestore.client()


def _uid_depuis_jeton(authorization):
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(401, "Connexion requise.")
    try:
        _db()
        return auth.verify_id_token(authorization[7:])["uid"]
    except Exception:
        raise HTTPException(401, "Session invalide.")


def _profil(uid):
    doc = _db().collection(COL_UTILISATEURS).document(uid).get()
    return doc.to_dict() if doc.exists else None


def role_requis(*roles):
    """Dépendance FastAPI : jeton valide, compte existant et actif, rôle autorisé."""

    def dependance(authorization: str | None = Header(None)):
        if os.environ.get("PRESENTIA_SANS_AUTH") == "1":  # tests dans /docs uniquement
            _db()
            return "dev"
        uid = _uid_depuis_jeton(authorization)
        profil = _profil(uid)
        if profil is None or profil.get("actif") is False or profil.get("role") not in roles:
            raise HTTPException(403, "Accès refusé pour ce compte.")
        return uid

    return dependance


admin_requis = role_requis("admin")
enseignant_requis = role_requis("enseignant")