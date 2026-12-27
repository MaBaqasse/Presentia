# Appel vocal (P4) : documentation

Ce document explique ce que fait le volet « appel vocal » de Présentia, où se trouve
chaque fichier, comment l'installer, le lancer et le tester. Il est écrit pour les autres
membres de l'équipe et pour toute personne qui relit les Pull Requests de P4.

## Résumé pour la Pull Request

- **Quoi** : l'enseignant dicte « nom, présent » ou « nom, absent » pour chaque étudiant.
  Le serveur transcrit la voix (Whisper), compare les noms entendus à la liste du groupe
  (RapidFuzz) et renvoie une proposition par étudiant. L'enseignant corrige et valide dans
  l'écran de validation commun (P3 / P5) : **aucune absence n'est créée sans validation humaine**.
- **Côté application (Flutter)** : l'écran *Appel vocal* enregistre le micro, un service envoie
  l'audio au serveur, puis l'écran de validation s'ouvre avec les propositions.
- **Côté serveur (Python / FastAPI)** : une route `POST /appel-vocal`, protégée comme
  `/appel-visage` (jeton Firebase, rôle enseignant).
- **Vie privée** : le serveur ne conserve pas l'audio. Notre code le lit en mémoire ; FastAPI peut
  toutefois le placer dans un **fichier temporaire** pendant la requête (au-delà d'environ 1 Mo).
  La route ferme ce fichier dès l'audio lu, ce qui le supprime ; sinon il est supprimé à la fin de la
  requête. Le fichier du téléphone est supprimé après l'analyse, **y compris en cas d'erreur**. Le texte
  transcrit n'est pas conservé.
- **Tests** : 23 tests automatiques ajoutés (matching, lecture audio, route) ; la suite complète
  du backend passe (82 tests au moment de l'écriture).

## Le parcours, étape par étape

1. **Application** : l'enseignant ouvre *Mes séances → Ouvrir → Appel vocal* et appuie sur le micro.
   L'écran enregistre en WAV 16 kHz mono (`appel_vocal_screen.dart`).
2. **Application** : « Arrêter et analyser » lit dans Firestore la séance et la liste du groupe
   (`SeanceService`), puis envoie l'audio et la liste au serveur (`appel_vocal_service.dart`).
3. **Serveur** : `routes_vocal.py` vérifie le jeton (enseignant), lit la liste du groupe et l'audio.
4. **Serveur** : `whisper_service.py` décode le WAV en mémoire et transcrit en français.
5. **Serveur** : `matching.py` coupe le texte à chaque « présent » / « absent », compare chaque nom
   à la liste du groupe et prépare une ligne par étudiant.
6. **Application** : l'écran de validation (`validation_appel_screen.dart`, P3 puis P5) affiche les
   lignes. L'enseignant choisit l'étudiant et le statut, puis valide : seulement alors les absences
   sont enregistrées (méthode « vocale »).

Le serveur ne lit pas Firestore : c'est l'application qui lui envoie la liste du groupe
(conforme au rapport de projet, section 3).

## Les fichiers

| Fichier | Rôle |
|---|---|
| `backend/routes_vocal.py` | Route `POST /appel-vocal` : contrôles d'entrée, appel de Whisper puis du matching, codes d'erreur. |
| `backend/whisper_service.py` | Lit le WAV (16 bits, mono ou stéréo, toute fréquence, converti en 16 kHz) et transcrit avec Whisper sur processeur. |
| `backend/matching.py` | Découpe du texte et association des noms aux étudiants (RapidFuzz). |
| `backend/main.py` | Deux lignes ajoutées : import et `include_router(vocal_router)`. |
| `backend/requirements.txt` | Dépendances de la voix (transformers, rapidfuzz). PyTorch s'installe à part (voir plus bas). |
| `backend/tests/test_vocal.py` | Tests de `matching.py` et de la lecture audio (sans charger Whisper). |
| `backend/tests/test_routes_vocal.py` | Tests de la route avec un faux texte (sans Whisper). |
| `lib/services/appel_vocal_service.dart` | `analyserAudio` : envoie l'audio et le groupe, lit `lignes`. Réponse de démonstration si le serveur est injoignable en mode hors ligne. |
| `lib/screens/enseignant/appel_vocal_screen.dart` | Écran 8 : micro, chronomètre, envoi, messages d'erreur, suppression du fichier audio. |

## Contrat de la route `POST /appel-vocal`

**Requête** (`multipart/form-data`), avec l'en-tête `Authorization: Bearer <jeton Firebase>` :

| Champ | Contenu |
|---|---|
| `audio` | Fichier WAV 16 bits PCM, 180 secondes et 15 Mo au maximum. |
| `groupe` | Texte JSON : `[{"id": "u-etu1", "prenom": "Salma", "nom": "Idrissi"}, ...]` |

**Réponse 200** :

```json
{
  "texte": "Idrissi Salma, présent. Tazi Youssef, absent.",
  "lignes": [
    { "etudiantId": "u-etu1", "entendu": "Idrissi Salma", "statut": "present",
      "confiance": 100, "etat": "reconnu", "methode": "vocale",
      "vues": null, "nbImages": null },
    { "etudiantId": "u-etu5", "entendu": null, "statut": null,
      "confiance": 0, "etat": "nonTraite", "methode": "vocale",
      "vues": null, "nbImages": null }
  ]
}
```

Les clés d'une ligne sont **exactement** celles de `LigneAppelVocal.toMap()` (Flutter) et de
`CLES_LIGNE` (`reponse_visage.py`). `confiance` est un entier de 0 à 100. `texte` sert au
débogage : l'application ne lit que `lignes`.

**Erreurs** :

| Code | Cas |
|---|---|
| 401 / 403 | Jeton absent ou invalide, ou compte qui n'est pas enseignant (géré par `auth_firebase.py`). |
| 413 | Audio de plus de 15 Mo. |
| 422 | Liste du groupe illisible, ou audio illisible, vide ou trop long (180 s). |
| 500 | Whisper a échoué (modèle absent, mémoire insuffisante). |

## Comment les noms sont reconnus (`matching.py`)

1. Le texte est coupé à chaque mot « présent » ou « absent » (accents et majuscules ignorés).
   Ce qui précède le mot est le nom entendu.
2. Chaque nom entendu est comparé à « prénom nom » de chaque étudiant avec
   `fuzz.token_sort_ratio` de RapidFuzz (l'ordre des mots n'a pas d'importance :
   « Idrissi Salma » et « Salma Idrissi » donnent le même score).
3. Décision, selon le meilleur score sur 100 :

| Situation | Ligne produite |
|---|---|
| Score ≥ 90, statut entendu, aucun autre étudiant à moins de 5 points, étudiant pas déjà cité | `reconnu` |
| Score entre 80 et 89, ou ambigu, ou statut non entendu, ou étudiant cité deux fois | `aVerifier` avec l'étudiant proposé |
| Score < 80 | `aVerifier` **sans** étudiant : l'enseignant le choisit |
| Étudiant jamais cité | `nonTraite`, sans statut |

Les seuils sont des constantes en tête de `matching.py` (`SEUIL_ASSOCIATION`, `SEUIL_RECONNU`,
`ECART_AMBIGU`) : valeurs de départ, à régler en semaine 3 avec le corpus de test.

## Installation du volet vocal

Depuis `backend/`, après l'installation du volet visages (voir `README.md`) :

```bash
source venv/bin/activate
pip install --no-cache-dir torch --index-url https://download.pytorch.org/whl/cpu
pip install --no-cache-dir -r requirements.txt
```

- PyTorch est installé **en version processeur** : la version par défaut de `pip` embarque des
  bibliothèques pour carte graphique et pèse plusieurs Go.
- Le modèle Whisper (`openai/whisper-base`, environ 300 Mo) se télécharge automatiquement au
  **premier appel** de la route : cet appel est donc plus long. Pour changer de modèle :
  `export PRESENTIA_WHISPER_MODELE=openai/whisper-small`.
- Prévoir environ 2 Go d'espace libre.

## Lancer et tester

```bash
cd backend
source venv/bin/activate
python -m pytest tests -v                       # tous les tests (Whisper n'est pas chargé)
uvicorn main:app --host 0.0.0.0 --port 8000     # serveur
```

Essai de la route avec une voix (serveur lancé avec `PRESENTIA_SANS_AUTH=1`, **uniquement en
local, jamais le jour de la démonstration**) :

```bash
arecord -f S16_LE -r 16000 -c 1 -d 8 ~/test_appel.wav     # dire : « Idrissi Salma, présent. »
curl -s -X POST http://127.0.0.1:8000/appel-vocal \
  -F "audio=@$HOME/test_appel.wav" \
  -F 'groupe=[{"id":"u1","prenom":"Salma","nom":"Idrissi"}]' | python3 -m json.tool
```

Le téléphone et l'ordinateur doivent être sur le même Wi-Fi ; l'adresse du serveur se règle dans la
boîte de dialogue « réglages du serveur » de l'application.

## Ce qui est vérifié, et ce qui reste à vérifier

Vérifié :

- [x] Tests automatiques du matching, de la lecture audio et de la route (23 tests).
- [x] Compilation Flutter de l'écran et du service (`flutter analyze` sans erreur).
- [x] Aucun conflit de fusion avec `main`.

À vérifier (à cocher quand c'est fait) :

- [ ] Transcription avec une vraie voix (`curl` ci-dessus).
- [ ] Parcours complet sur téléphone avec un compte enseignant : séance, micro, validation.
- [ ] Réglage des seuils sur un corpus (Common Voice et voix de l'équipe), prévu en semaine 3.

## Limites connues

- Whisper peut mal écrire un nom propre marocain : la ligne passe alors « à vérifier » ou
  « non traité », et l'enseignant corrige dans l'écran de validation.
- Le premier appel après le démarrage du serveur est lent (chargement du modèle).
- Un seul calcul Whisper à la fois (un verrou protège le processeur).
- Fichier temporaire : pendant la requête, FastAPI peut écrire l'audio dans un fichier temporaire du
  serveur (au-delà d'environ 1 Mo). Il est supprimé à la fermeture de la requête ; ce n'est donc pas
  « jamais sur le disque », mais « jamais conservé ».
- Si le micro est refusé ou indisponible, l'écran passe en enregistrement **simulé** : les lignes
  viennent de `reponseSimulee`, pas de Whisper. L'écran affiche « Mode démonstration » et transmet
  `simule: true` à `ValidationAppelArgs`, ce qui fait apparaître le bandeau « simulé » dans l'écran de
  validation. Le résultat est le même quand le serveur est injoignable en mode hors ligne
  (`AppConfig.modeHorsLigne`), comme pour l'appel par visages.
- Les boutons (micro et « Arrêter et analyser ») sont bloqués dès le premier appui : un indicateur
  `_occupe` est posé avant le premier `await`, donc un double appui est ignoré.
- Le fichier audio du téléphone est supprimé dans un bloc `finally` : après un succès **et** après
  une erreur. Après une erreur, l'enseignant refait l'appel (message affiché à l'écran).
- La trace de l'appel dans la collection `appelsVocaux` (sans audio), prévue au rapport, n'est
  pas encore faite.

## Qui possède quoi

| Fichier | Propriétaire (rapport v2.3) |
|---|---|
| `routes_vocal.py`, `whisper_service.py`, `matching.py`, `main.py`, `requirements.txt` | P4 |
| `appel_vocal_service.dart`, `appel_vocal_screen.dart` | P4 |
| `validation_appel_screen.dart` | P5 (écrit par P3 puis repris) |
| `auth_firebase.py`, `routes_visage.py`, `reponse_visage.py` | P1 (utilisés, non modifiés) |
