# Présentia

> **L’appel intelligent, par la voix ou le visage.**

Application mobile Flutter de gestion des absences, avec appel vocal ou par visages, assisté par intelligence artificielle.
Projet du module **Développement Mobile** (équipe de 5 personnes).

## Le principe

L'enseignant fait l'appel par la voix (il dicte chaque nom suivi de « présent » ou « absent ») ou par une courte vidéo de la classe. L'IA propose un résultat, puis l'enseignant **valide avant tout enregistrement** : aucune absence n'est créée sans validation humaine.

Trois espaces :

| Rôle           | Ce qu'il fait                                      |
| -------------- | -------------------------------------------------- |
| Étudiant       | Consulte ses absences, dépose une réclamation      |
| Enseignant     | Appel manuel, vocal ou par visages, réclamations   |
| Administrateur | Comptes, affectations, statistiques                |

## État du projet

Présentation prévue le 28 décembre 2026.

Sur `main` :

- connexion Firebase, avec redirection selon le rôle ;
- espace administrateur : comptes, affectations, statistiques ;
- espace enseignant : séances, feuille d'appel, réclamations ;
- appel par visages : analyse d'une vidéo par le serveur, puis validation par l'enseignant ;
- espace étudiant : absences et réclamations, enregistrées dans Firestore ;
- serveur FastAPI : comptes et appel par visages.
- appel vocal : transcription par le serveur, puis validation par l'enseignant ;
- notifications : bannière dans l'application et notification sur le téléphone (Cloud Messaging).

Encore à terminer :

- réglage des seuils de reconnaissance.

## Technologies

- Flutter et Dart (application mobile Android)
- `provider` pour la gestion d'état (par exemple, savoir qui est connecté)
- `intl` pour les dates, `fl_chart` pour les graphiques
- `flutter_launcher_icons` (outil de développement) pour l'icône de l'application
- Firebase (Authentication, Firestore, Cloud Messaging)
- Backend Python FastAPI ; OpenCV (YuNet et SFace) pour les visages ; Whisper prévu pour la voix

## Installer le projet chez soi

### Prérequis

1. **Flutter** (canal `stable`), installé et vérifié avec `flutter doctor`.
2. **Android Studio** pour le SDK Android et l'émulateur (ou un téléphone Android avec le débogage USB activé).
3. **VS Code** avec les extensions **Flutter** et **Dart**.
4. **Git**.

La contrainte de version du projet est `sdk: ^3.10.0` (voir `pubspec.yaml`). Les versions utilisées par l'équipe sont dans le tableau de la section [Équipe](#équipe).

### Étapes

```bash
# 1. Cloner le dépôt
git clone https://github.com/<PSEUDO>/presentia.git
cd presentia

# 2. Télécharger les dépendances
flutter pub get

# 3. Démarrer un émulateur (Android Studio > Device Manager) puis vérifier qu'il est vu
flutter devices

# 4. Lancer l'application
flutter run
```

Ou, dans VS Code : ouvrir le dossier (`code .`), choisir l'appareil en bas à droite, puis **F5**.

> ⚠️ **Ne lancez jamais `flutter create`.** Le projet existe déjà. Un deuxième `flutter create` produirait un projet différent et casserait le dépôt.

### En cas de problème

| Message                                             | Piste                                                                                  |
| --------------------------------------------------- | -------------------------------------------------------------------------------------- |
| `flutter: command not found`                        | Flutter n'est pas dans le `PATH` : ouvrir un nouveau terminal ou relire l'installation |
| Erreurs d'imports en rouge                          | Lancer `flutter pub get`                                                               |
| `flutter pub get` échoue                            | Envoyer à P1 le message d'erreur exact et le résultat de `flutter --version`           |
| Erreur de licences Android                          | `flutter doctor --android-licenses`                                                    |
| L'émulateur ne démarre pas                          | Vérifier la virtualisation (`kvm-ok` sous Linux)                                       |
| Comportement étrange après un changement de branche | `flutter clean` puis `flutter pub get`                                                 |
| L'ancienne icône de l'application s'affiche encore  | Désinstaller l'application du téléphone ou de l'émulateur, puis relancer               |

Les avertissements `deprecated_member_use` au sujet de `package:flutter/material.dart` sont **connus et volontairement ignorés** : ce sont de simples messages de niveau `info`, pas des erreurs. Pour ne voir que les vrais problèmes :

```bash
flutter analyze | grep -v deprecated_member_use
```

## Lancer les tests

```bash
flutter test
```

Ils vérifient notamment les modèles, la connexion, les droits par rôle et les messages d'erreur. Après avoir modifié `MockData`, relancez-les.

## Structure du projet

```
presentia/
+-- pubspec.yaml                  (P1 uniquement)
+-- README.md
+-- assets/images/                logo.png, launcher_foreground.png
+-- test/                         tests automatiques (P1)
+-- android/                      configuration Android (icône, nom de l'application)
+-- backend/                      serveur Python (comptes, appel par visages)
+-- firestore.rules               règles de sécurité (P1)
+-- lib/
    +-- main.dart, app.dart
    +-- core/
    |   +-- theme/                app_colors.dart, app_theme.dart
    |   +-- routes/               app_routes.dart
    |   +-- widgets/              custom_button, custom_text_field, status_chip,
    |                             app_bar_custom, logout_button
    +-- models/                   utilisateur, groupe, module, affectation,
    |                             seance, absence, reclamation, ligne_appel_vocal
    +-- data/                     mock_data.dart (données factices)
    +-- services/                 authentification, séances, appel par visages, etc.
    +-- screens/
        +-- auth/                 Connexion
        +-- admin/                Comptes, Création de compte, Affectations,
        |                         Statistiques, AdminShell
        +-- enseignant/           Séances, Feuille d'appel, Réclamations,
        |                         Appel vocal, Appel visage, Validation
        +-- etudiant/             Mes absences, Nouvelle réclamation
```

## Se connecter à l'application

La connexion utilise Firebase Authentication. Le rôle (admin, enseignant, étudiant) est lu dans le
document `utilisateurs/{uid}` de Firestore. Les identifiants sont créés par l'administrateur dans
l'application : demandez-les à P1, ne les écrivez jamais dans le dépôt.

Pour travailler hors ligne avec des comptes de test, lancez en mode debug :

    flutter run --dart-define=AUTH_SIMULEE=true

Comptes simulés (mot de passe `123456`) : `admin@univ.ma`, `enseignant1@univ.ma`, `etudiant1@univ.ma`.
Cette option est ignorée dans une version installée (release).

## Qui fait quoi (semaine 1)

| Personne | Écrans                                                               | Dossier                                                   |
| -------- | -------------------------------------------------------------------- | --------------------------------------------------------- |
| **P1**   | Connexion, thème, routes, widgets communs, modèles, données factices | `core/`, `models/`, `data/`, `services/`, `screens/auth/` |
| **P2**   | Comptes, Création de compte, Affectations, Statistiques              | `screens/admin/`                                          |
| **P3**   | Mes séances, Feuille d'appel, Réclamations reçues                    | `screens/enseignant/` (fichiers de P3)                    |
| **P4**   | Appel vocal, Validation de l'appel                                   | `screens/enseignant/` (fichiers de P4)                    |
| **P5**   | Mes absences, Nouvelle réclamation, intégration                      | `screens/etudiant/`                                       |

Les écrans de départ sont des fichiers qui n'affichent que leur titre : **chaque propriétaire remplace le contenu de ses propres fichiers**.

## Règles de travail

1. **Un fichier, un propriétaire.** Chacun ne modifie que ses fichiers.
2. Tout changement dans `core/`, `models/`, `data/mock_data.dart`, `services/auth_service.dart` ou `pubspec.yaml` passe par **P1**. Besoin d'un package, d'un champ de modèle, d'un widget ? Demandez à P1.
3. On ne travaille **jamais directement sur `main`**.
4. Les couleurs viennent de `AppColors`, jamais de valeurs écrites en dur. Le bleu est la couleur de l'application ; le vert, le rouge, l'orange et le gris sont réservés aux **statuts**.
5. On navigue par **routes nommées** (`AppRoutes`), sans importer l'écran d'un collègue.
6. Pour passer une donnée d'un écran à un autre, on passe **l'identifiant** (voir ci-dessous).

## Utiliser le socle

### Couleurs, thème et widgets

Le thème global (`AppTheme`) règle déjà les barres de titre, boutons, champs et cartes : inutile de redéfinir leurs couleurs. Chaque widget commun a un mini-guide en commentaire en tête de son fichier (`lib/core/widgets/`).

| Widget            | Usage                                                                   |
| ----------------- | ----------------------------------------------------------------------- |
| `AppBarCustom`    | Barre de titre. Options : `actions`, `showBackButton`, `showLogout`     |
| `CustomButton`    | Bouton. Options : `icon`, `color`, `outlined`, `isLoading`, `fullWidth` |
| `CustomTextField` | Champ de saisie (mot de passe avec « œil »), `validator` pour un `Form` |
| `StatusChip`      | Pastille de statut : `present`, `absent`, `pending`, `neutral`          |
| `LogoutButton`    | Icône de déconnexion avec confirmation                                  |

### Savoir qui est connecté

```dart
import 'package:provider/provider.dart';
import 'package:presentia/services/auth_service.dart';

// dans build() ou initState()
final user = context.read<AuthService>().utilisateur!;
final seances = MockData.seancesDeEnseignant(user.id);
```

Utilisez `context.read` et **non** `context.watch` : avec `watch`, l'écran se reconstruit au moment de la déconnexion avec un utilisateur vide et peut planter.

### Données factices

`lib/data/mock_data.dart` contient les groupes, modules, utilisateurs, affectations, séances, absences, réclamations et le résultat simulé de l'appel vocal. Des raccourcis existent, par exemple `MockData.seancesDeEnseignant(id)`, `MockData.absencesDeSeance(id)` ou `MockData.absencesDeEtudiant(id)`. Pour retrouver un objet à partir de son identifiant : `MockData.seanceParId(id)`, `absenceParId`, `utilisateurParId`, `moduleParId`, `groupeParId`.

Pour modifier un statut, on ne change pas l'objet : on crée une copie avec `copyWith` (par exemple `absence.copyWith(statut: StatutAbsence.present)`).

### Passer des données d'un écran à un autre

**On passe l'identifiant (un `String`) dans `arguments`, jamais l'objet entier.** L'écran qui reçoit va chercher l'objet lui-même (dans `MockData` aujourd'hui, dans Firestore en semaine 2). C'est comme donner un numéro de dossier plutôt qu'une photocopie : le numéro renvoie toujours à la version à jour.

```dart
// Envoyer (par exemple le bouton « Ouvrir » de Mes séances)
Navigator.pushNamed(context, AppRoutes.feuilleAppel, arguments: seance.id);

// Recevoir (dans build, jamais dans initState)
final seanceId = AppRoutes.lireArgument<String>(context);
final seance = MockData.seanceParId(seanceId);
if (seance == null) {
  return const Scaffold(body: Center(child: Text('Séance introuvable')));
}
```

| Écran             | Argument attendu                                                            |
| ----------------- | --------------------------------------------------------------------------- |
| `feuilleAppel`    | `String` : identifiant de la séance                                         |
| `appelVocal`      | `String` : identifiant de la séance                                         |
| `validationAppel` | `String` : identifiant de la séance (semaine 2 : petite classe d'arguments) |
| `reclamationForm` | `String` : identifiant de l'absence (`idSeance_idEtudiant`)                 |
| `compteForm`      | `String?` : identifiant du compte à modifier (absent = création)            |
| Les autres        | aucun                                                                       |

Pour renvoyer un résultat à l'écran précédent : `Navigator.pop(context, valeur)` et `await Navigator.pushNamed(...)`.

### Déconnexion

Le bouton se place **uniquement sur l'écran d'accueil de chaque rôle** :

```dart
import 'package:presentia/core/widgets/logout_button.dart';

// AppBar classique
AppBar(title: const Text('Mes séances'), actions: const [LogoutButton()])

// Avec AppBarCustom
const AppBarCustom(title: 'Mes séances', showBackButton: false, showLogout: true)
```

### Navigation par onglets (barre du bas)

L'espace administrateur (P2) a une barre du bas fixe, avec **un navigateur par onglet** : un formulaire s'ouvre dans l'onglet sans cacher la barre, chaque onglet garde sa place, et le bouton Retour d'Android est géré. Son fichier `admin_shell.dart` sert de **référence**. L'espace enseignant suit le même modèle (onglets Séances et Réclamations). L'étudiant n'a qu'un écran principal, donc pas de barre.

Règle importante dans une coquille : les routes d'un onglet doivent transmettre `settings: settings` à `MaterialPageRoute`, sinon les `arguments` n'arrivent pas à l'écran.

## Workflow Git

Une branche par personne :

| Personne | Branche                                   |
| -------- | ----------------------------------------- |
| P1       | `p1-...` (une branche par fonctionnalité) |
| P2       | `p2-admin`                                |
| P3       | `p3-seances`                              |
| P4       | `p4-vocal`                                |
| P5       | `p5-etudiant`                             |

### Au quotidien

```bash
# Récupérer la dernière version de main
git checkout main
git pull

# Créer sa branche (une seule fois)
git checkout -b p2-admin        # remplacer par sa propre branche

# Travailler, puis enregistrer
git add .
git commit -m "Écran Comptes : liste et recherche"
git push -u origin p2-admin     # -u seulement au premier envoi
```

Avant `git add .`, lancez `git status` pour vérifier que **seuls vos fichiers** sont modifiés.

### Récupérer les nouveautés de `main` dans sa branche

Par exemple quand P1 publie une nouvelle version du socle :

```bash
git checkout main
git pull
git checkout p2-admin
git merge main
flutter pub get
```

### Proposer son travail

1. Sur GitHub : **Pull Request** de sa branche vers `main`.
2. Elle est **relue par une autre personne**, puis fusionnée.
3. En cas de conflit, ne pas forcer : prévenir l'équipe.

Messages de commit : courts, au présent, utiles (« Écran Comptes : liste et recherche »).

## Logo et icône

Le logo est dans `assets/images/logo.png`. L'icône Android a été générée avec `flutter_launcher_icons` (configuration à la fin de `pubspec.yaml`) : les fichiers générés sont dans `android/app/src/main/res/`. Seule P1 les régénère, avec `dart run flutter_launcher_icons`.

## Rappel des couleurs

| Couleur        | Code      | Usage                               |
| -------------- | --------- | ----------------------------------- |
| Bleu principal | `#1565C0` | Barres de titre, boutons principaux |
| Bleu foncé     | `#0D47A1` | Titres, éléments actifs             |
| Turquoise      | `#00838F` | Bouton « Appel vocal »              |
| Vert           | `#2E7D32` | Présent, réclamation acceptée       |
| Rouge          | `#C62828` | Absent, réclamation refusée         |
| Orange         | `#EF6C00` | En attente, à vérifier              |
| Gris           | `#757575` | Non traité, éléments inactifs       |

Utilisation : `AppColors.primary`, `AppColors.present`, etc. (fichier `lib/core/theme/app_colors.dart`).

## Équipe

| Personne | Nom    | Rôle principal                                                 | Flutter | Dart    |
| -------- | ------ | -------------------------------------------------------------- | ------- | ------- |
| P1       | Maroua | Socle, authentification, serveur des visages, règles Firestore | <x.y.z> | <x.y.z> |
| P2       | Hanan  | Espace admin, comptes                                          | <x.y.z> | 3.10.8  |
| P3       | <nom>  | Espace enseignant                                              | <x.y.z> | <x.y.z> |
| P4       | <nom>  | <rôle>                                                         | <x.y.z> | <x.y.z> |
| P5       | Hajar  | Intégration, README, tests de bout en bout | 3.50.2  | 3.14.2  |

Le projet exige `sdk: ^3.10.0` : un Dart plus ancien ne peut pas le compiler.

## Lancer le serveur (backend)

Python 3.10 ou plus. Depuis le dossier `backend/` :

    python3 -m venv venv
    source venv/bin/activate            # Windows : venv\Scripts\activate
    pip install -r requirements_visage.txt
    python scripts/telecharger_modeles.py
    python -m pytest tests -v
    uvicorn main:app --reload --host 0.0.0.0 --port 8000

Vérifier : `curl http://localhost:8000/sante` doit répondre `{"ok":true}`.

Adresse du serveur dans l'application :

- émulateur Android : `http://10.0.2.2:8000` (valeur par défaut) ;
- téléphone : `flutter run --dart-define=API_URL=http://ADRESSE_DE_L_ORDINATEUR:8000`
  (même réseau Wi-Fi).

Le détail des échanges entre les volets IA est dans `backend/CONTRAT_IA.md`.
Les modèles (`backend/models/`), les photos de test et les clés Firebase ne sont jamais versionnés.

## Règles de sécurité Firestore

Elles sont dans `firestore.rules`. Seul P1 les modifie. Rôles : un étudiant ne lit que ses absences et
ses réclamations ; un enseignant ne lit et n'écrit que ses séances ; `visages`, `appelsVocaux` et `appelsVisages` ne sont accessibles qu'au serveur. Dans `notifications`, l'enseignant écrit celles de ses séances, et l'étudiant lit les siennes et les marque comme lues.

Conséquence : les requêtes Firestore doivent filtrer (`where('enseignantId', isEqualTo: uid)`,
`where('etudiantId', isEqualTo: uid)`, etc.). Un `get()` de toute la collection est refusé.
