# Contrat entre les volets IA

Version 0.5, décidée par P1 après les remarques de P2. Ce fichier est dans `backend/CONTRAT_IA.md`.
Il ne change qu'avec l'accord de tous ; chaque changement incrémente la version.

## Changements depuis la version 0.4

1. `POST /appel-visage` exige un compte enseignant actif (jeton Firebase). Dépendances partagées dans `backend/auth_firebase.py` : `role_requis`, `admin_requis`, `enseignant_requis`.
2. `ApiClient` et `ApiException` sont livrés (`lib/core/api/api_client.dart`).
3. `main.py` monte les routes de comptes.

## Changements depuis la version 0.3

1. **Règle d'unicité de l'empreinte (`comptes.py`, P2).** À la création et à la modification d'un étudiant,
   le serveur refuse en HTTP 409 (« Cette photo correspond déjà à un autre compte. ») toute photo dont la
   ressemblance (cosinus) avec l'empreinte d'un **autre** compte atteint `SEUIL_DOUBLON` (0,5, valeur de
   départ). Le contrôle a lieu avant toute écriture : un refus ne crée rien et ne modifie rien. Les empreintes
   orphelines (compte supprimé, document `visages` resté) sont ignorées. Cette règle est distincte de la règle
   anti-doublon de la version 0.3, qui évite de compter deux fois un visage détecté deux fois sur une même image.
2. **Contrainte entre les deux seuils.** On doit avoir : **`SEUIL_DOUBLON` ≤ seuil « reconnu » de `decider` (P5)**.
   Sinon, deux comptes acceptés pourraient être confondus à l'appel (exemple : « reconnu » à 0,40 et
   `SEUIL_DOUBLON` à 0,5 : deux comptes à 0,45 sont acceptés, et le visage de l'un dépasse 0,40 avec
   l'empreinte de l'autre). Valeurs actuelles (0,5 et environ 0,36 conseillé par OpenCV pour SFace) : la
   condition n'est donc **pas encore respectée**. Elle se règle par la mesure, pas à l'avance : avec les faux
   positifs d'`evaluer.py` (P3) en semaine 3, on baisse `SEUIL_DOUBLON` vers le seuil minimal de `decider`, ou on
   relève celui-ci. Baisser `SEUIL_DOUBLON` refuse plus de photos légitimes à l'inscription : mesures de P2 sur
   ses photos de test, 0,18 à 0,40 entre personnes différentes et 0,979 pour la même photo (petit échantillon,
   à revalider sur le jeu de test LFW). En attendant, l'association un pour un image par image et la validation
   par l'enseignant limitent le risque de confusion.
3. **Une seule implémentation de la ressemblance.** `comptes.py` utilise `visage_service.ressemblance(a, b)`
   (pas de seconde implémentation du cosinus).
4. **Seuil de netteté.** 100 pour l'API (création et modification de compte), 60 pour l'import LFW
   (paramètre `seuil_nettete`, réservé au script d'import). Mesures de P1 sur 100 photos de LFW : voir la
   section 2.

## Changements depuis la version 0.2

1. Les réglages de P2 sont adoptés tels quels : score YuNet 0,8, NMS 0,3, visage d'au moins **15 %** de la largeur de l'image, image d'au moins 200 pixels sur son plus petit côté.
2. **La règle anti-doublon de P2 est dans `empreinte_inscription`** : un même visage détecté deux fois ne compte que pour un.
3. `visage_service.py` expose aussi `ressemblance(a, b)` (similarité cosinus), `bgr_uint8(image)` (conversion des images LFW de scikit-learn, RGB entre 0 et 1, vers BGR 0 à 255) et `mesurer_photo(octets)` (mesures sans erreur, pour régler les seuils).
4. Pour les images de la **classe** (`visages_de_image`), l'image n'est réduite que si elle dépasse 1920 pixels : les visages du fond sont petits, la réduction à 640 pixels ne vaut que pour les photos d'inscription.
5. `empreinte_inscription` accepte un paramètre nommé facultatif `seuil_nettete` (défaut : `SEUIL_NETTETE`, 100), réservé au script d'import de LFW de P2. Il ne modifie que le contrôle « floue ».

## Changements de la version 0.2 par rapport à la 0.1

1. Le nom de la fonction d'inscription est fixé : **`empreinte_inscription`** (et non `empreinte_unique`).
2. `PhotoRefusee` a deux attributs, **`.code`** et **`.message`** ; le message est un texte français prêt à afficher à l'administrateur.
3. Les réglages de la vérification d'une photo sont **dans une seule fonction**, celle de P1 (voir la section 2).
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

def ressemblance(a: list[float], b: list[float]) -> float:
    """Similarité cosinus entre deux empreintes (utilisée par comptes.py pour la règle d'unicité)."""

def visages_de_image(image) -> list[dict]:
    """Un dictionnaire par visage détecté :
       {"boite": [x, y, largeur, hauteur], "score": float, "empreinte": list[float]}"""
```

Import prévu côté P2 : `from visage_service import PhotoRefusee, empreinte_inscription, ressemblance`.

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

Ces valeurs sont des **points de départ**.

**Mesure du seuil de netteté sur 100 photos de LFW** (`scripts/mesurer_nettete.py --n 100`, `slice_=None`, P1) :
verdicts à 100 pour les photos normales : 16 acceptées, 75 floues, 9 « plusieurs visages ».

| Seuil de netteté | Photos normales refusées | Photos floues acceptées |
| ---------------- | ------------------------ | ----------------------- |
| 30               | 9 %                      | 0 %                     |
| 40               | 26 %                     | 0 %                     |
| 60               | 49 %                     | 0 %                     |
| 100              | 82 %                     | 0 %                     |
| 150              | 96 %                     | 0 %                     |

Netteté des photos normales avec exactement un visage (n = 91) : minimum 16,3 ; 5 % des photos sous 26,2 ;
25 % sous 38,8 ; médiane 60,1 ; 75 % sous 85,5 ; 95 % sous 139,8. Les photos de LFW sont plus petites et moins
nettes que des photos d'inscription : le seuil de 100 viendrait donc refuser la plupart d'entre elles. Le choix
qui en découle :

- **API (création et modification de compte) : 100**, valeur réglée sur des photos réelles (selfie 302, portrait de
  studio 570, flou 6,7). Elle reste à confirmer sur quelques photos d'inscription réelles avec `mesurer_photo(octets)` ;
- **import de LFW : 60**, via `seuil_nettete`, réservé au script d'import de P2. La suggestion de la mesure (24) vaut
  pour LFW seulement ; elle n'est pas adoptée pour ne pas changer la composition du groupe de test `g1` déjà
  importé et utilisé par P3.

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

Contrainte (version 0.4) : `SEUIL_DOUBLON` (`comptes.py`) ≤ seuil « reconnu » de `decider`
(voir « Changements depuis la version 0.3 », point 2). Elle n'est pas encore respectée : à régler avec P5 et P3.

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
- `confiance` est un **entier de 0 à 100** (pas une fraction : `96`, et non `0.96`).
- `statut` : `"present"`, `"absent"` ou `null` ; `etat` : `"reconnu"`, `"aVerifier"`, `"nonReconnu"` ou `"sansPhoto"`.
- `vues` vaut `null` pour un étudiant sans photo.
- Une ligne par étudiant du groupe envoyé.

Erreur (HTTP 4xx ou 5xx) : `{"erreur": "code", "message": "texte lisible"}`, avec les codes
`video_illisible`, `video_trop_longue`, `aucun_visage_detecte`, `serveur`.

Le serveur supprime la vidéo et les images **dans tous les cas**, même en cas d'erreur.

## 4 bis. `comptes.py` (P2) : codes de réponse utiles à l'application

Les routes de comptes renvoient `{"detail": "texte lisible"}` en cas d'erreur ; l'application affiche ce texte tel quel.

| Code | Cas                                                                                                       |
| ---- | --------------------------------------------------------------------------------------------------------- |
| 401  | Pas de jeton, ou session invalide                                                                         |
| 403  | Compte connecté qui n'est pas administrateur                                                              |
| 404  | Compte introuvable (modification)                                                                         |
| 409  | Adresse e-mail déjà utilisée, ou photo qui correspond déjà à un autre compte (règle d'unicité)            |
| 422  | Photo refusée (voir le tableau des codes de `PhotoRefusee`), photo absente pour un étudiant, rôle inconnu |

`POST /appel-visage` (route de P1) exige un jeton d'enseignant : 401 sans jeton ou avec une session invalide, 403 pour tout autre rôle ou un compte désactivé. La vérification est dans `backend/auth_firebase.py` (`admin_requis`, `enseignant_requis`).
Une couche réseau commune (`ApiClient`, livrée dans `lib/core/api/api_client.dart`) laisse passer le texte de `detail` des erreurs 409 et 422.

## 5. Flutter

```dart
// appel_visage_service.dart (P4)
Future<ResultatAppelVisage> analyserVideo({
  required String seanceId,
  required String cheminVideo,
});
// lève ApiException(message) si le serveur est injoignable ou répond une erreur
// (ApiException et ApiClient : livrés, lib/core/api/api_client.dart)

class ResultatAppelVisage {
  final List<LigneAppelVocal> lignes;
  final int visagesNonIdentifies;
  final int nbImages;
}
```

- L'adresse du serveur est `AppConfig.apiBaseUrl` (fichier de P1, `lib/core/config/app_config.dart`).
- L'écran 13 (`appel_visage_screen.dart`) appelle `analyserVideo`, puis ouvre l'écran de validation avec
  `ValidationAppelArgs(seanceId, lignes, visagesNonIdentifies)` (décision 1 du rapport P1).
- Appel conseillé pour `analyserVideo` :

  ```dart
  final json = await ApiClient.instance.post(
    '/appel-visage',
    champs: {'groupe': jsonEncode(groupe)},
    fichiers: [FichierEnvoi.chemin('video', cheminVideo, 'classe.mp4')],
    delai: const Duration(seconds: 90),
  );
  ```

  `ApiClient` ajoute `Authorization: Bearer <jeton>`, redemande un jeton frais après un 401 (une seule fois) et lève
  `ApiException(message)`. Il lit `detail` (routes de comptes) et `message` (`/appel-visage`).

## 6. Dépendances : `requirements_visage.txt` (P1)

Le fichier `backend/requirements_visage.txt` fait référence. Il contient notamment :

```
opencv-python>=4.8,<5
numpy
scipy
fastapi
uvicorn
python-multipart
httpx
scikit-learn
pytest
```

(P2 a constaté des fausses détections avec OpenCV 5 : la limite haute évite que quelqu'un installe cette version par erreur.)

## 7. Livraisons

| Qui | Quoi                                                                                            | État          |
| --- | ----------------------------------------------------------------------------------------------- | ------------- |
| P1  | `PhotoRefusee`, `empreinte_inscription`, `visages_de_image`, mesure du seuil de netteté sur LFW | Fait          |
| P2  | `importer_visages.py` ; règle d'unicité dans `comptes.py`                                       | Fait, testée  |
| P3  | `extraire_images`, `generer_video_test.py`, `evaluer.py`                                        | Voir le dépôt |
| P5  | `decider`                                                                                       | Voir le dépôt |
| P4  | `analyserVideo`                                                                                 | Voir le dépôt |
| P1  | `POST /appel-visage` complet ; vérification du jeton Firebase et `ApiClient`                    | Semaine 3     |

## 8. Questions encore ouvertes

1. Quel ordinateur héberge le serveur de démonstration, et quelle adresse utilise-t-on (l'émulateur Android et un téléphone n'ont pas la même) ?
2. Durée maximale de la vidéo (15 secondes) et taille maximale du fichier.
3. Les seuils de la décision (reconnu, à vérifier) sont réglés en semaine 3 sur le jeu de test, **avec la contrainte `SEUIL_DOUBLON` ≤ seuil « reconnu »**.
4. Comment signaler un problème : un message court avec l'erreur exacte.
5. ~~Branchement du routeur `comptes` dans `main.py`~~ : fait (P1). `main.py` monte `routes_visage` et `comptes` (préfixe `/comptes` défini dans `comptes.py`).
