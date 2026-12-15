# Contrat entre les volets IA (semaine 2)

Version 0.3, décidée par P1 après les remarques de P2. Ce fichier est dans `backend/CONTRAT_IA.md`.
Il ne change qu'avec l'accord de tous ; chaque changement incrémente la version.

## Changements depuis la version 0.2

1. Les réglages de P2 sont adoptés tels quels : score YuNet 0,8, NMS 0,3, visage d'au moins **15 %** de la largeur de l'image, image d'au moins 200 pixels sur son plus petit côté.
2. **La règle anti-doublon de P2 est dans `empreinte_inscription`** : un même visage détecté deux fois ne compte que pour un.
3. `visage_service.py` expose aussi `ressemblance(a, b)` (similarité cosinus), `bgr_uint8(image)` (conversion des images LFW de scikit-learn, RGB entre 0 et 1, vers BGR 0 à 255) et `mesurer_photo(octets)` (mesures sans erreur, pour régler les seuils).
4. Pour les images de la **classe** (`visages_de_image`), l'image n'est réduite que si elle dépasse 1920 pixels : les visages du fond sont petits, la réduction à 640 pixels ne vaut que pour les photos d'inscription.
5. `empreinte_inscription` accepte un paramètre nommé facultatif `seuil_nettete` (défaut : `SEUIL_NETTETE`, 100), réservé au script d'import de LFW de P2. Il ne modifie que le contrôle « floue ».

## Changements de la version 0.2 par rapport à la 0.1

1. Le nom de la fonction d'inscription est fixé : **`empreinte_inscription`** (et non `empreinte_unique`).
2. `PhotoRefusee` a deux attributs, **`.code`** et **`.message`** ; le message est un texte français prêt à afficher à l'administrateur.
3. Les réglages de la vérification d'une photo sont **dans une seule fonction**, celle de P1 (voir le point 2 ci-dessous).
4. `opencv-python` est limité aux versions **4.8 et suivantes, mais inférieures à 5** (`>=4.8,<5`).
5. Les identifiants sont des **chaînes opaques** : ce sont les `uid` Firebase en conditions réelles ; `u-etu1` n'apparaît que dans les données factices.

## Conventions

- Python 3.10+, `numpy`, `opencv-python>=4.8,<5`.
- **Une image** est un tableau NumPy `uint8`, valeurs de 0 à 255, ordre des couleurs **BGR** (convention OpenCV).
  Les images de LFW (scikit-learn) sont en **RGB** : les convertir (`cv2.cvtColor(img, cv2.COLOR_RGB2BGR)`)
  et vérifier l'échelle des pixels avant de les écrire dans une vidéo.
- **Une empreinte** est une liste de 128 nombres décimaux.
- **La ressemblance** entre deux empreintes est la similarité cosinus. La `confiance` d'une ligne vaut `round(ressemblance * 100)`, un entier de 0 à 100.
- **Un identifiant d'étudiant** est une chaîne opaque. En conditions réelles, c'est l'`uid` Firebase : c'est aussi l'identifiant du document `visages/{uid}`
  et la valeur de `etudiantId` dans les réponses. Aucun code ne doit supposer un format (`u-etu1` n'existe que dans `MockData`).

## 1. `extraction_images.py` (P3)

```python
def extraire_images(chemin_video: str, nb_images: int = 4) -> list[dict]:
    """Retourne nb_images (3 ou 4) dictionnaires, triés par instant :
       {"image": ndarray BGR, "instant_s": float, "nettete": float}
       Lève ErreurVideo(message) si la vidéo est illisible ou trop courte."""
```

Version simple d'abord : images prises à intervalle fixe, sans choix de netteté.

## 2. `visage_service.py` (P1)

```python
class PhotoRefusee(Exception):
    def __init__(self, code: str, message: str):
        super().__init__(message)
        self.code = code          # voir la liste ci-dessous
        self.message = message    # texte français, affiché tel quel à l'administrateur

def empreinte_inscription(octets_image: bytes, *, seuil_nettete: float | None = None) -> list[float]:
    """Photo d'inscription : doit contenir EXACTEMENT un visage net.
       Renvoie l'empreinte (128 nombres) ou lève PhotoRefusee.
       seuil_nettete : réservé au script d'import de LFW ; None = SEUIL_NETTETE (100).
       Ne jamais le transmettre depuis une route de l'API."""

def visages_de_image(image) -> list[dict]:
    """Un dictionnaire par visage détecté :
       {"boite": [x, y, largeur, hauteur], "score": float, "empreinte": list[float]}"""
```

Import prévu côté P2 : `from visage_service import PhotoRefusee, empreinte_inscription`.

| Code                | Message affiché                                                    |
| ------------------- | ------------------------------------------------------------------ |
| `image_illisible`   | Le fichier n'est pas une image lisible.                            |
| `aucun_visage`      | Aucun visage détecté. Utilisez une photo de face, bien éclairée.   |
| `plusieurs_visages` | Plusieurs visages détectés. La photo doit contenir un seul visage. |
| `trop_petite`       | Le visage est trop petit. Rapprochez-vous ou recadrez la photo.    |
| `floue`             | La photo est floue. Utilisez une photo nette.                      |

### Réglages de la vérification

Ils sont définis **une seule fois**, comme constantes en tête de `visage_service.py`. `comptes.py` (les routes `/verifier-photo` et `/creer`)
appelle `empreinte_inscription` et ne recopie **aucun** seuil : les deux routes donnent donc toujours le même verdict.

| Constante                               | Valeur     | Rôle                                                                                                                                                                                                                |
| --------------------------------------- | ---------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `COTE_MIN_IMAGE`                        | 200        | Plus petit côté de l'image d'origine, en pixels. En dessous : `trop_petite`                                                                                                                                         |
| `TAILLE_MAX`                            | 640        | Plus grand côté après réduction (l'image n'est jamais agrandie), avant YuNet                                                                                                                                        |
| `SCORE_MIN_DETECTION`, `NMS_SEUIL`      | 0,8 et 0,3 | Réglages de YuNet                                                                                                                                                                                                   |
| `DOUBLON_SCORE_MIN`, `DOUBLON_DISTANCE` | 0,8 et 0,5 | Règle anti-doublon : après tri par score, un 2e visage ne compte que si son score est ≥ 0,8 **et** si son centre est à plus de 0,5 × la largeur du visage principal ; sinon, c'est le même visage détecté deux fois |
| `LARGEUR_MIN_VISAGE`                    | 0,15       | Largeur du visage divisée par la largeur de l'image. En dessous : `trop_petite`. Mesures de P2 : 0,51 à 0,54                                                                                                        |
| `SEUIL_NETTETE`, `TAILLE_NETTETE`       | 100 et 128 | Variance du Laplacien du visage redimensionné en 128×128. En dessous : `floue`. Mesures de P2 : flou 6,7 ; selfie 302 ; portrait de studio 570                                                                      |

Ordre des contrôles : image illisible, image trop petite, aucun visage, plusieurs visages, visage trop petit, photo floue.
Le code `trop_petite` couvre donc deux cas : une image de moins de 200 pixels et un visage de moins de 15 % de la largeur.

Ces valeurs sont des **points de départ**. Le seuil de netteté est revérifié sur 100 photos de LFW (`slice_=None`) avec
`scripts/mesurer_nettete.py` avant la fin du mercredi 16/12, parce que les photos de LFW sont plus petites et moins nettes que celles de P2.
La répartition est envoyée à P2 **avant** toute modification publiée.

## 3. `matching_visage.py` (P5)

```python
def decider(visages_par_image: list[list[dict]],
            etudiants: list[dict],
            empreintes: dict[str, list[float]]) -> dict:
    """visages_par_image : pour chaque image, la liste renvoyée par visages_de_image
       etudiants  : [{"id": ..., "prenom": ..., "nom": ...}, ...]  (le groupe)
       empreintes : {id_etudiant: empreinte}  (un étudiant absent du dictionnaire est "sans photo")
       Retourne la réponse JSON décrite au point 4.
       Ordre obligatoire : association un pour un IMAGE PAR IMAGE, puis fusion entre images."""
```

## 4. `routes_visage.py` (P1) : l'API

`GET /sante` renvoie `{"ok": true}`.

`POST /appel-visage` (requête `multipart/form-data`) :

- `video` : le fichier vidéo (15 secondes au plus) ;
- `groupe` : un texte JSON, la liste des étudiants `[{"id": "<uid>", "prenom": "Salma", "nom": "Idrissi"}, ...]`.

Réponse 200 :

```json
{
  "lignes": [
    {
      "etudiantId": "<uid>",
      "entendu": null,
      "statut": "present",
      "confiance": 96,
      "etat": "reconnu",
      "methode": "visage",
      "vues": 4,
      "nbImages": 4
    },
    {
      "etudiantId": "<uid>",
      "entendu": null,
      "statut": null,
      "confiance": 0,
      "etat": "sansPhoto",
      "methode": "visage",
      "vues": null,
      "nbImages": 4
    }
  ],
  "visagesNonIdentifies": 2,
  "nbImages": 4
}
```

- Les clés d'une ligne sont **exactement** celles de `LigneAppelVocal.toMap()` côté Flutter.
- `statut` : `"present"`, `"absent"` ou `null` ; `etat` : `"reconnu"`, `"aVerifier"`, `"nonReconnu"` ou `"sansPhoto"`.
- Une ligne par étudiant du groupe envoyé.

Erreur (HTTP 4xx ou 5xx) : `{"erreur": "code", "message": "texte lisible"}`, avec les codes
`video_illisible`, `video_trop_longue`, `aucun_visage_detecte`, `serveur`.

Le serveur supprime la vidéo et les images **dans tous les cas**, même en cas d'erreur.

## 5. Flutter

```dart
// appel_visage_service.dart (P4)
Future<ResultatAppelVisage> analyserVideo({
  required String seanceId,
  required String cheminVideo,
});
// lève ApiException(message) si le serveur est injoignable ou répond une erreur

class ResultatAppelVisage {
  final List<LigneAppelVocal> lignes;
  final int visagesNonIdentifies;
  final int nbImages;
}
```

- L'adresse du serveur est `AppConfig.apiBaseUrl` (fichier de P1, `lib/core/config/app_config.dart`).
- L'écran 13 (`appel_visage_screen.dart`) appelle `analyserVideo`, puis ouvre l'écran de validation avec
  `ValidationAppelArgs(seanceId, lignes, visagesNonIdentifies)` (décision 1 du rapport P1).

## 6. Dépendances : `requirements_visage.txt` (P1)

```
opencv-python>=4.8,<5
numpy
scipy
```

(P2 a constaté des fausses détections avec OpenCV 5 : la limite haute évite que quelqu'un installe cette version par erreur.)

## 7. Livraisons : des versions simples d'abord

| Qui | Quoi                                                                                                     | Quand                         |
| --- | -------------------------------------------------------------------------------------------------------- | ----------------------------- |
| P1  | `PhotoRefusee`, `empreinte_inscription`, `visages_de_image` (livrés), mesure du seuil de netteté sur LFW | mardi 15/12 et mercredi 16/12 |
| P3  | `extraire_images` à intervalle fixe, `generer_video_test.py`                                             | J1 à J3                       |
| P2  | `importer_visages.py`                                                                                    | mi-semaine                    |
| P5  | `decider` avec des données factices                                                                      | J3                            |
| P4  | `analyserVideo` avec une réponse enregistrée (avant que le serveur soit prêt)                            | J3                            |
| P1  | `POST /appel-visage` complet                                                                             | J4 à J5                       |

## 8. Questions encore ouvertes

1. Quel ordinateur héberge le serveur de démonstration, et quelle adresse utilise-t-on (l'émulateur Android et un téléphone n'ont pas la même) ?
2. Durée maximale de la vidéo (15 secondes) et taille maximale du fichier.
3. Les seuils de la décision (reconnu, à vérifier) sont réglés en semaine 3 sur le jeu de test.
4. Comment signaler un problème : un message court avec l'erreur exacte.
