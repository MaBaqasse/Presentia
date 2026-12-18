import os
import secrets
import string

import firebase_admin
import numpy as np
from fastapi import APIRouter, Depends, File, Form, Header, HTTPException, UploadFile
from firebase_admin import auth, credentials, firestore

from verif_visage import ErreurPhoto, verifier_photo

# Quand P1 livre visage_service.py, l'empreinte réelle est calculée et stockée.
try:
    from visage_service import PhotoRefusee, empreinte_inscription
except ImportError:
    empreinte_inscription = None
    PhotoRefusee = ErreurPhoto

# Contrat v0.4 : une seule implémentation de la ressemblance (celle de P1).
# Import séparé : si elle manque, l'empreinte réelle reste disponible et le
# cosinus numpy ci-dessous sert de repli.
try:
    from visage_service import ressemblance as _ressemblance_service
except ImportError:
    _ressemblance_service = None

CLE = os.environ.get("FIREBASE_CLE", "cle-firebase.json")  # hors Git
COL_UTILISATEURS = "utilisateurs"
COL_VISAGES = "visages"
ROLES = {"etudiant", "enseignant"}  # l'admin n'est pas créé depuis l'app

# Similarité cosinus à partir de laquelle une photo est refusée parce qu'elle
# ressemble trop à celle d'un autre compte. Mesures sur le jeu de test : même
# photo 0,979 ; personnes différentes entre 0,18 et 0,40. Valeur de départ, à
# confirmer avec P1 ; la variable d'environnement ne sert qu'à un réglage ponctuel.
# Contrainte (contrat v0.4) : doit rester <= au seuil « reconnu » de decider (P5).
SEUIL_DOUBLON = float(os.environ.get("SEUIL_DOUBLON", "0.5"))

router = APIRouter(prefix="/comptes")


def _db():
    """Initialise Firebase au premier besoin (verifier-photo marche sans clé)."""
    if not firebase_admin._apps:
        firebase_admin.initialize_app(credentials.Certificate(CLE))
    return firestore.client()


def admin_requis(authorization: str | None = Header(None)):
    """Seul un administrateur connecté peut gérer les comptes."""
    if os.environ.get("PRESENTIA_SANS_AUTH") == "1":  # tests dans /docs uniquement
        _db()
        return "dev"
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(401, "Connexion requise.")
    try:
        db = _db()
        uid = auth.verify_id_token(authorization[7:])["uid"]
    except Exception:
        raise HTTPException(401, "Session invalide.")
    doc = db.collection(COL_UTILISATEURS).document(uid).get()
    if not doc.exists or doc.to_dict().get("role") != "admin":
        raise HTTPException(403, "Réservé à l'administrateur.")
    return uid


def _mot_de_passe() -> str:
    alphabet = string.ascii_letters + string.digits
    return "".join(secrets.choice(alphabet) for _ in range(10))


def _empreinte(octets: bytes, seuil_nettete=None):
    """Vérifie la photo. Renvoie l'empreinte si visage_service existe, sinon None.
    seuil_nettete : réservé aux scripts (importer_visages.py). Aucune route
    de l'API ne le transmet (contrat : seuil par défaut de P1)."""
    try:
        if empreinte_inscription is not None:
            if seuil_nettete is None:
                return empreinte_inscription(octets)
            return empreinte_inscription(octets, seuil_nettete=seuil_nettete)
        verifier_photo(octets)
        return None
    except (ErreurPhoto, PhotoRefusee) as e:
        raise HTTPException(422, detail=str(getattr(e, "message", e)))


def _similarite(a, b) -> float:
    """Similarité cosinus : visage_service.ressemblance si disponible,
    sinon calcul numpy équivalent (repli)."""
    if _ressemblance_service is not None:
        return float(_ressemblance_service(list(a), list(b)))
    a = np.asarray(a, dtype=np.float32).ravel()
    b = np.asarray(b, dtype=np.float32).ravel()
    return float(a @ b / (np.linalg.norm(a) * np.linalg.norm(b)))


def verifier_empreinte_libre(db, empreinte, uid_exclu: str | None = None):
    """Refuse (409) une empreinte trop proche de celle d'un autre compte.

    On compare la similarité cosinus, pas l'égalité : deux photos de la même
    personne donnent des empreintes proches, rarement identiques.
    uid_exclu : le compte en cours de modification (sa propre empreinte
    ne compte pas). Le message ne dit pas quel compte est concerné.
    Une empreinte orpheline (compte supprimé sans son document visages) est
    ignorée : elle ne doit bloquer personne.
    """
    if empreinte is None:
        return
    v = np.asarray(empreinte, dtype=np.float32).ravel()
    if np.linalg.norm(v) == 0:
        return
    for doc in db.collection(COL_VISAGES).stream():
        if doc.id == uid_exclu:
            continue
        autre = np.asarray(doc.to_dict().get("empreinte", []), dtype=np.float32).ravel()
        if autre.size != v.size or np.linalg.norm(autre) == 0:
            continue
        if _similarite(v, autre) >= SEUIL_DOUBLON:
            # Le compte n'est consulté que pour les empreintes trop proches.
            if not db.collection(COL_UTILISATEURS).document(doc.id).get().exists:
                continue
            raise HTTPException(409, "Cette photo correspond déjà à un autre compte.")


@router.post("/verifier-photo")
async def verifier(photo: UploadFile = File(...)):
    _empreinte(await photo.read())
    return {"ok": True}


@router.post("/creer")
async def creer(
    prenom: str = Form(...),
    nom: str = Form(...),
    email: str = Form(...),
    role: str = Form(...),
    groupe_id: str | None = Form(None),
    photo: UploadFile | None = File(None),
    _=Depends(admin_requis),
):
    if role not in ROLES:
        raise HTTPException(422, "Rôle inconnu.")
    octets = await photo.read() if photo else b""
    if role == "etudiant" and not octets:
        raise HTTPException(422, "Une photo du visage est obligatoire pour un étudiant.")
    empreinte = _empreinte(octets) if octets else None

    db = _db()
    # Avant de créer le compte dans Firebase Auth : pas de compte orphelin.
    verifier_empreinte_libre(db, empreinte)

    mdp = _mot_de_passe()
    try:
        user = auth.create_user(
            email=email, password=mdp, display_name=f"{prenom} {nom}"
        )
    except auth.EmailAlreadyExistsError:
        raise HTTPException(409, "Cette adresse e-mail est déjà utilisée.")
    except ValueError as e:  # e-mail mal formé
        raise HTTPException(422, str(e))

    try:
        db.collection(COL_UTILISATEURS).document(user.uid).set({
            "prenom": prenom,
            "nom": nom,
            "email": email,
            "role": role,
            "groupeId": groupe_id if role == "etudiant" else None,
            "actif": True,
            "tokenFcm": None,
            "visageEnregistre": empreinte is not None,
        })
        if empreinte is not None:
            db.collection(COL_VISAGES).document(user.uid).set({
                "empreinte": empreinte,
                "modele": "sface",
                "date": firestore.SERVER_TIMESTAMP,
            })
    except Exception:
        auth.delete_user(user.uid)  # pas de compte à moitié créé
        raise HTTPException(500, "Création impossible, réessayez.")

    # Le mot de passe n'est renvoyé qu'une fois, à l'administrateur.
    return {
        "id": user.uid,
        "motDePasse": mdp,
        "visageEnregistre": empreinte is not None,
    }


@router.post("/{uid}/modifier")
async def modifier(
    uid: str,
    prenom: str = Form(...),
    nom: str = Form(...),
    groupe_id: str | None = Form(None),
    photo: UploadFile | None = File(None),
    _=Depends(admin_requis),
):
    """Sans nouvelle photo, l'empreinte actuelle est conservée.
    Il n'existe pas de suppression de photo : elle est obligatoire."""
    db = _db()
    ref = db.collection(COL_UTILISATEURS).document(uid)
    doc = ref.get()
    if not doc.exists:
        raise HTTPException(404, "Compte introuvable.")
    role = doc.to_dict().get("role")

    champs = {"prenom": prenom.strip(), "nom": nom.strip()}
    if role == "etudiant":
        champs["groupeId"] = groupe_id

    octets = await photo.read() if photo else b""
    if role == "etudiant" and octets:
        empreinte = _empreinte(octets)  # lève 422 si la photo est refusée
        if empreinte is not None:
            # Avant toute écriture : un refus ne modifie rien.
            verifier_empreinte_libre(db, empreinte, uid_exclu=uid)
            db.collection(COL_VISAGES).document(uid).set({
                "empreinte": empreinte,
                "modele": "sface",
                "date": firestore.SERVER_TIMESTAMP,
            })
            champs["visageEnregistre"] = True

    ref.update(champs)
    auth.update_user(uid, display_name=f"{champs['prenom']} {champs['nom']}")
    return {"ok": True, "visageEnregistre": champs.get("visageEnregistre")}


@router.post("/{uid}/desactiver")
def desactiver(uid: str, _=Depends(admin_requis)):
    db = _db()
    auth.update_user(uid, disabled=True)
    db.collection(COL_UTILISATEURS).document(uid).update({"actif": False})
    return {"ok": True}


@router.post("/{uid}/reactiver")
def reactiver(uid: str, _=Depends(admin_requis)):
    db = _db()
    auth.update_user(uid, disabled=False)
    db.collection(COL_UTILISATEURS).document(uid).update({"actif": True})
    return {"ok": True}


@router.post("/{uid}/reinitialiser")
def reinitialiser(uid: str, _=Depends(admin_requis)):
    _db()
    mdp = _mot_de_passe()
    auth.update_user(uid, password=mdp)
    return {"motDePasse": mdp}