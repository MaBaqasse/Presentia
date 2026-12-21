# Backend de Présentia

Serveur Python (FastAPI) : comptes, notifications, appel vocal et appel par visages.
Les règles entre les volets sont dans `CONTRAT_IA.md`.
**Ne jamais définir `PRESENTIA_SANS_AUTH=1` le jour de la démonstration** : il désactive la vérification du jeton.

## Installer le volet visages (P1)

Python 3.10 ou plus. Depuis ce dossier (`backend/`) :

```bash
python3 -m venv venv
source venv/bin/activate            # Windows : venv\Scripts\activate
pip install -r requirements_visage.txt
python scripts/telecharger_modeles.py
python -m pytest tests -v
```

- `telecharger_modeles.py` enregistre YuNet (détection) et SFace (empreintes) dans `models/`, avec vérification
  de leur somme de contrôle. Si le téléchargement automatique échoue, le script affiche les deux adresses à ouvrir
  dans un navigateur (bouton « Download raw file »), à enregistrer dans `models/`.
- Les tests doivent donner **32 réussis, 0 ignoré** une fois les modèles présents (31 réussis et 1 ignoré sans les modèles).
- `models/` n'est pas versionné dans Git.

## Régler la netteté d'une photo d'inscription

```bash
python scripts/mesurer_nettete.py --n 100              # 100 photos de LFW
python scripts/mesurer_nettete.py --dossier mes_photos # ou vos propres photos
```

Le script affiche la répartition de la netteté des photos normales et de leurs versions floutées, puis la
part de photos refusées à tort pour chaque seuil possible. Le seuil se change à un seul endroit :
`SEUIL_NETTETE` en tête de `visage_service.py`.

Pour importer des photos de LFW, plus petites et moins nettes, `empreinte_inscription` accepte un paramètre
nommé `seuil_nettete` (par exemple `seuil_nettete=40`). Il est réservé au script d'import : les routes de
l'API (`/verifier-photo`, `/creer`) ne doivent jamais le transmettre.

## Utiliser le service depuis un autre fichier

```python
from visage_service import PhotoRefusee, empreinte_inscription, visages_de_image, ressemblance, bgr_uint8

try:
    empreinte = empreinte_inscription(octets_de_la_photo)   # liste de 128 nombres
except PhotoRefusee as erreur:
    print(erreur.code, erreur.message)                       # message prêt à afficher

# Images de LFW (scikit-learn) : RGB entre 0 et 1, il faut convertir pour OpenCV
image = bgr_uint8(lfw.images[0])
visages = visages_de_image(image)   # [{"boite": [...], "score": ..., "empreinte": [...]}, ...]
```
