"""Transcription de l'appel vocal avec Whisper (Hugging Face Transformers).

L'application envoie un fichier WAV (16 bits). Ce module le décode en mémoire
et ne crée aucun fichier. (Avant d'arriver ici, FastAPI peut avoir placé la
requête dans un fichier temporaire ; routes_vocal.py le ferme dès la lecture.)
Le modèle se charge une seule fois, au premier appel (environ 300 Mo pour
"whisper-base"). Pour changer de modèle :
    export PRESENTIA_WHISPER_MODELE=openai/whisper-small
"""

import io
import os
import threading
import wave

import numpy as np

MODELE = os.environ.get("PRESENTIA_WHISPER_MODELE", "openai/whisper-base")
FREQUENCE = 16000  # Hz, imposé par Whisper
DUREE_MAX = 180  # secondes
JETONS_MAX = 200  # taille du contexte (noms du groupe)
# phrases que Whisper invente quand l'enregistrement ne contient pas de parole
PHRASES_INVENTEES = ("amara.org", "sous-titres réalisés", "sous-titrage")

_pipeline = None
_verrou = threading.Lock()  # un seul calcul à la fois sur le processeur


class AudioInvalide(ValueError):
    """Audio illisible, vide ou trop long (message prêt à afficher)."""


def lire_wav(octets: bytes) -> np.ndarray:
    """Décode un WAV 16 bits en tableau mono, 16 kHz, valeurs entre -1 et 1."""
    try:
        with wave.open(io.BytesIO(octets), "rb") as w:
            canaux = w.getnchannels()
            largeur = w.getsampwidth()
            freq = w.getframerate()
            nb = w.getnframes()
            if largeur != 2:
                raise AudioInvalide("Format audio non pris en charge : envoyez un WAV 16 bits.")
            if freq <= 0 or nb == 0:
                raise AudioInvalide("Enregistrement vide.")
            if nb / freq > DUREE_MAX:
                raise AudioInvalide(f"Enregistrement trop long (maximum {DUREE_MAX} secondes).")
            brut = w.readframes(nb)
    except (wave.Error, EOFError) as erreur:
        raise AudioInvalide("Fichier audio illisible : envoyez un fichier WAV.") from erreur

    audio = np.frombuffer(brut, dtype="<i2").astype(np.float32) / 32768.0
    if canaux > 1:
        audio = audio[: len(audio) // canaux * canaux].reshape(-1, canaux).mean(axis=1)
    if freq != FREQUENCE:
        cible = max(1, int(len(audio) * FREQUENCE / freq))
        audio = np.interp(
            np.linspace(0, len(audio) - 1, cible),
            np.arange(len(audio)),
            audio,
        ).astype(np.float32)
    return audio


def _charger():
    global _pipeline
    if _pipeline is None:
        from transformers import pipeline  # import tardif : le serveur démarre vite

        _pipeline = pipeline("automatic-speech-recognition", model=MODELE)
    return _pipeline


def preparer_contexte(tokenizer, noms: list[str]):
    """Liste des noms du groupe, donnée à Whisper pour l'orienter vers eux.

    Renvoie (texte, jetons). Whisper n'accepte qu'un contexte court : si le
    groupe est grand, seuls les derniers noms sont gardés.
    """
    # les mots de statut sont cités une fois chacun, à la fin (la partie toujours
    # gardée), sans les rattacher à un étudiant pour ne pas orienter la réponse
    texte = "Étudiants : " + ", ".join(noms) + ". Chaque nom est suivi du mot présent ou absent."
    jetons = tokenizer.get_prompt_ids(texte, return_tensors="pt")
    if len(jetons) > JETONS_MAX:  # on garde le premier jeton (marque de contexte)
        jetons = jetons[[0, *range(len(jetons) - JETONS_MAX + 1, len(jetons))]]
    return texte, jetons


def transcrire(octets_wav: bytes, noms: list[str] | None = None) -> str:
    """Renvoie le texte dit en français."""
    audio = lire_wav(octets_wav)
    with _verrou:
        whisper = _charger()
        options = {"language": "french", "task": "transcribe"}
        contexte = ""
        if noms:
            contexte, options["prompt_ids"] = preparer_contexte(whisper.tokenizer, noms)
        sortie = whisper(
            {"raw": audio, "sampling_rate": FREQUENCE},
            chunk_length_s=30,
            generate_kwargs=options,
        )
    texte = str(sortie["text"]).strip()
    if contexte:  # selon la version de Transformers, il peut être recopié en tête
        texte = texte.removeprefix(contexte).strip()
    if any(phrase in texte.lower() for phrase in PHRASES_INVENTEES):
        raise AudioInvalide("Aucune voix détectée : refaites l'enregistrement.")
    return texte