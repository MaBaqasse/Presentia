"""Envoi des notifications sur le téléphone (FCM). P5.

L'application écrit d'abord la notification dans Firestore, puis demande au
serveur de l'envoyer. Seul son identifiant est reçu : le destinataire et le
texte sont relus dans la base, jamais fournis par l'application.
"""

from fastapi import APIRouter, Depends, Form, HTTPException
from firebase_admin import messaging

from auth_firebase import COL_UTILISATEURS, _db, enseignant_requis

router = APIRouter(prefix="/notifications")


@router.post("/envoyer")
def envoyer(notificationId: str = Form(...), uid: str = Depends(enseignant_requis)):
    db = _db()
    doc = db.collection("notifications").document(notificationId).get()
    if not doc.exists:
        raise HTTPException(404, "Notification introuvable.")
    notification = doc.to_dict()

    seance = db.collection("seances").document(notification["seanceId"]).get()
    # « dev » : uniquement avec PRESENTIA_SANS_AUTH=1 (tests dans /docs).
    if uid != "dev" and (not seance.exists or seance.to_dict().get("enseignantId") != uid):
        raise HTTPException(403, "Cette séance n'est pas la vôtre.")

    etudiant = db.collection(COL_UTILISATEURS).document(notification["etudiantId"]).get()
    jeton = etudiant.to_dict().get("tokenFcm") if etudiant.exists else None
    if not jeton:
        return {"envoyee": False}  # l'étudiant ne s'est connecté sur aucun téléphone

    try:
        messaging.send(messaging.Message(
            notification=messaging.Notification(title="Présentia", body=notification["message"]),
            token=jeton,
        ))
    except messaging.UnregisteredError:
        return {"envoyee": False}  # application désinstallée ou compte déconnecté
    return {"envoyee": True}
