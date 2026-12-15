"""Télécharge les deux modèles de reconnaissance de visages (OpenCV Zoo) dans backend/models/.

    python scripts/telecharger_modeles.py

* YuNet (détection des visages)       : environ 0,2 Mo
* SFace (empreintes de 128 nombres)   : environ 37 Mo

Chaque fichier est vérifié avec sa somme de contrôle SHA-256. Les fichiers ne sont pas versionnés
dans Git (le dossier models/ est dans .gitignore).
"""

import argparse
import hashlib
import os
import sys
import urllib.request

DOSSIER = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "models")

BASE = "https://github.com/opencv/opencv_zoo/raw/main/models/"
PAGE = "https://github.com/opencv/opencv_zoo/blob/main/models/"

MODELES = {
    "face_detection_yunet_2023mar.onnx": (
        "face_detection_yunet/face_detection_yunet_2023mar.onnx",
        "8f2383e4dd3cfbb4553ea8718107fc0423210dc964f9f4280604804ed2552fa4",
    ),
    "face_recognition_sface_2021dec.onnx": (
        "face_recognition_sface/face_recognition_sface_2021dec.onnx",
        "0ba9fbfa01b5270c96627c4ef784da859931e02f04419c829e83484087c34e79",
    ),
}


def somme(chemin: str) -> str:
    h = hashlib.sha256()
    with open(chemin, "rb") as f:
        for bloc in iter(lambda: f.read(1024 * 1024), b""):
            h.update(bloc)
    return h.hexdigest()


def telecharger(nom: str, chemin_relatif: str, attendue: str, ignorer_somme: bool) -> bool:
    destination = os.path.join(DOSSIER, nom)
    if os.path.isfile(destination) and somme(destination) == attendue:
        print(f"[ok]     {nom} est déjà là.")
        return True

    url = BASE + chemin_relatif
    print(f"[...]    téléchargement de {nom} ...")
    temporaire = destination + ".part"
    try:
        with urllib.request.urlopen(url, timeout=120) as reponse, open(temporaire, "wb") as sortie:
            while True:
                bloc = reponse.read(1024 * 1024)
                if not bloc:
                    break
                sortie.write(bloc)
    except Exception as erreur:  # réseau, DNS, pare-feu...
        if os.path.exists(temporaire):
            os.remove(temporaire)
        print(f"[ERREUR] {nom} : {erreur}")
        print("         Téléchargement manuel : ouvrez cette page dans un navigateur,")
        print(f"         {PAGE + chemin_relatif}")
        print(f"         cliquez sur « Download raw file » et enregistrez le fichier dans {os.path.abspath(DOSSIER)}")
        return False

    # Un fichier minuscule qui commence par « version https://git-lfs » n'est qu'un pointeur.
    with open(temporaire, "rb") as f:
        debut = f.read(40)
    if debut.startswith(b"version https://git-lfs"):
        os.remove(temporaire)
        print(f"[ERREUR] {nom} : GitHub a renvoyé un pointeur et non le modèle. Faites le téléchargement manuel :")
        print(f"         {PAGE + chemin_relatif}")
        return False

    obtenue = somme(temporaire)
    if obtenue != attendue and not ignorer_somme:
        os.remove(temporaire)
        print(f"[ERREUR] {nom} : somme de contrôle différente.")
        print(f"         attendue : {attendue}")
        print(f"         obtenue  : {obtenue}")
        print("         (relancez avec --ignorer-somme si vous savez que le modèle a été mis à jour)")
        return False

    os.replace(temporaire, destination)
    print(f"[ok]     {nom} enregistré ({os.path.getsize(destination) // 1024} Ko).")
    return True


def main() -> int:
    parseur = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parseur.add_argument("--ignorer-somme", action="store_true", help="ne pas refuser une somme de contrôle différente")
    arguments = parseur.parse_args()

    os.makedirs(DOSSIER, exist_ok=True)
    resultats = [telecharger(nom, chemin, somme_attendue, arguments.ignorer_somme)
                 for nom, (chemin, somme_attendue) in MODELES.items()]
    if all(resultats):
        print("Modèles prêts dans", os.path.abspath(DOSSIER))
        return 0
    return 1


if __name__ == "__main__":
    sys.exit(main())
