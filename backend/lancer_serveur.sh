#!/usr/bin/env bash
# Lance le serveur de démonstration. Usage : ./lancer_serveur.sh
set -e
cd "$(dirname "$0")"

# La démonstration doit TOUJOURS vérifier les jetons.
unset PRESENTIA_SANS_AUTH

[ -d venv ] || { echo "Créez le venv : python3 -m venv venv && pip install -r requirements_visage.txt"; exit 1; }
source venv/bin/activate

[ -f cle-firebase.json ] || [ -n "$FIREBASE_CLE" ] || { echo "cle-firebase.json introuvable (demandez-la à P1)."; exit 1; }
[ -f models/face_detection_yunet_2023mar.onnx ] || python scripts/telecharger_modeles.py

IP=$(hostname -I 2>/dev/null | awk '{print $1}')
echo "Serveur sur http://${IP:-localhost}:8000  (saisir cette adresse dans l'app : appui long sur le logo)"
exec uvicorn main:app --host 0.0.0.0 --port 8000