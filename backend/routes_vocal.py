"""Route de l'appel vocal (P4) : audio + liste du groupe -> propositions.

Même principe que /appel-visage (routes_visage.py, P1) :
  - réservée aux enseignants (jeton Firebase vérifié par auth_firebase) ;
  - le serveur ne lit pas Firestore : l'application envoie la liste du groupe ;
  - notre code lit l'audio en mémoire et ne l'écrit nulle part ; FastAPI peut
    toutefois le placer dans un fichier temporaire pendant la requête (au-delà
    d'environ 1 Mo) : la route le ferme dès qu'il est lu, ce qui le supprime ;
  - rien n'est écrit en base : l'enseignant valide dans l'application.
"""

import json
import logging

from fastapi import APIRouter, Depends, File, Form, UploadFile

from auth_firebase import enseignant_requis
from matching import associer
from routes_visage import _erreur  # même format d'erreur que /appel-visage
from whisper_service import AudioInvalide, transcrire

router = APIRouter()

TAILLE_MAX = 15 * 1024 * 1024  # 15 Mo : environ 7 minutes de WAV 16 kHz mono


def _lire_groupe(texte: str) -> list[dict]:
    """La liste du groupe : [{"id": ..., "prenom": ..., "nom": ...}, ...]."""
    groupe = json.loads(texte)
    if not isinstance(groupe, list) or not all(
        isinstance(e, dict) and isinstance(e.get("id"), str) for e in groupe
    ):
        raise ValueError("groupe invalide")
    return groupe


@router.post("/appel-vocal")
def appel_vocal(
    audio: UploadFile = File(...),
    groupe: str = Form(...),
    _uid=Depends(enseignant_requis),
):
    try:
        etudiants = _lire_groupe(groupe)
    except ValueError:  # JSON illisible ou mauvaise forme
        return _erreur(422, "groupe_invalide", "La liste du groupe est illisible.")

    try:
        octets = audio.file.read(TAILLE_MAX + 1)
    finally:
        audio.file.close()  # supprime tout de suite l'éventuel fichier temporaire
    if len(octets) > TAILLE_MAX:
        return _erreur(413, "audio_trop_lourd", "L'enregistrement est trop long : refaites l'appel en plusieurs fois.")

    try:
        noms = [f"{e.get('prenom', '')} {e.get('nom', '')}".strip() for e in etudiants]
        texte = transcrire(octets, [n for n in noms if n])
    except AudioInvalide as erreur:
        return _erreur(422, "audio_invalide", str(erreur))
    except Exception:  # modèle absent, mémoire insuffisante...
        logging.exception("Transcription impossible")
        return _erreur(500, "transcription_impossible", "La transcription a échoué sur le serveur.")

    return {"lignes": associer(texte, etudiants), "texte": texte}