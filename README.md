# Présentia

> **Faites l'appel avec votre voix.**

Application mobile Flutter de gestion des absences, avec appel vocal assisté par intelligence artificielle.
Projet du module **Développement Mobile** (équipe de 5 personnes).

## Le principe

L'enseignant dicte le nom de chaque étudiant suivi de « présent » ou « absent ». L'IA transcrit, puis l'enseignant **valide avant tout enregistrement** : aucune absence n'est créée sans validation humaine.

Trois espaces :

| Rôle           | Ce qu'il fait                                      |
| -------------- | -------------------------------------------------- |
| Étudiant       | Consulte ses absences, dépose une réclamation      |
| Enseignant     | Appel manuel ou vocal, traitement des réclamations |
| Administrateur | Comptes, affectations, statistiques                |

## État du projet

**Semaine 1 (maquettes) :** 12 écrans navigables avec des données factices. Pas encore de Firebase ni de backend : tout fonctionne sans connexion internet et sans serveur.

Le planning complet se trouve dans le rapport du projet.

## Technologies

- Flutter et Dart (application mobile Android)
- `provider` pour la gestion d'état
- `intl` pour les dates, `fl_chart` pour les graphiques
- Semaine 2 : Firebase (Authentication, Firestore, Cloud Messaging) et backend Python FastAPI avec Whisper

## Installer le projet chez soi

### Prérequis

1. **Flutter** (canal `stable`), installé et vérifié avec `flutter doctor`.
2. **Android Studio** pour le SDK Android et l'émulateur (ou un téléphone Android avec le débogage USB activé).
3. **VS Code** avec les extensions **Flutter** et **Dart**.
4. **Git**.

> **Version de Flutter :** `<à compléter par P1 avec le résultat de flutter --version>`
> Utilisez tous la même version pour éviter les différences de comportement.

### Étapes

```bash
# 1. Cloner le dépôt
git clone https://github.com/TON_PSEUDO/presentia.git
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
| Erreur de licences Android                          | `flutter doctor --android-licenses`                                                    |
| L'émulateur ne démarre pas                          | Vérifier la virtualisation (`kvm-ok` sous Linux)                                       |
| Comportement étrange après un changement de branche | `flutter clean` puis `flutter pub get`                                                 |

Les avertissements `deprecated_member_use` au sujet de `package:flutter/material.dart` sont **connus et volontairement ignorés** : ce sont de simples messages, pas des erreurs.

## Structure du projet

```
presentia/
+-- pubspec.yaml            (P1 uniquement)
+-- README.md
+-- assets/images/
+-- lib/
    +-- main.dart, app.dart
    +-- core/
    |   +-- theme/          app_colors.dart, app_theme.dart
    |   +-- routes/         app_routes.dart
    |   +-- widgets/        widgets communs
    +-- models/             modèles de données
    +-- data/               mock_data.dart (données factices)
    +-- services/           services (semaine 2)
    +-- screens/
        +-- auth/           Connexion
        +-- admin/          Comptes, Création de compte, Affectations, Statistiques
        +-- enseignant/     Séances, Feuille d'appel, Réclamations, Appel vocal, Validation
        +-- etudiant/       Mes absences, Nouvelle réclamation
```

## Qui fait quoi (semaine 1)

| Personne | Écrans                                                               | Dossier                                      |
| -------- | -------------------------------------------------------------------- | -------------------------------------------- |
| **P1**   | Connexion, thème, routes, widgets communs, modèles, données factices | `core/`, `models/`, `data/`, `screens/auth/` |
| **P2**   | Comptes, Création de compte, Affectations, Statistiques              | `screens/admin/`                             |
| **P3**   | Mes séances, Feuille d'appel, Réclamations reçues                    | `screens/enseignant/` (fichiers de P3)       |
| **P4**   | Appel vocal, Validation de l'appel                                   | `screens/enseignant/` (fichiers de P4)       |
| **P5**   | Mes absences, Nouvelle réclamation, intégration                      | `screens/etudiant/`                          |

Les écrans de départ sont des fichiers vides qui affichent seulement leur titre : **chaque propriétaire remplace le contenu de ses propres fichiers**.

## Règles de travail

1. **Un fichier, un propriétaire.** Chacun ne modifie que ses fichiers.
2. Tout changement dans `core/`, `models/` ou `pubspec.yaml` passe par **P1**. Besoin d'un package ou d'un champ de modèle ? Demandez à P1.
3. On ne travaille **jamais directement sur `main`**.
4. Les couleurs viennent de `AppColors`, jamais de valeurs écrites en dur. Le bleu est la couleur de l'application ; le vert, le rouge, l'orange et le gris sont réservés aux **statuts**.

## Workflow Git

Une branche par personne :

| Personne | Branche       |
| -------- | ------------- |
| P1       | `p1-base`     |
| P2       | `p2-admin`    |
| P3       | `p3-seances`  |
| P4       | `p4-vocal`    |
| P5       | `p5-etudiant` |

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

### Récupérer les nouveautés de `main` dans sa branche

Par exemple quand P1 publie le thème et les widgets communs :

```bash
git checkout main
git pull
git checkout p2-admin
git merge main
```

### Proposer son travail

1. Sur GitHub : **Pull Request** de sa branche vers `main`.
2. Elle est **relue par une autre personne**, puis fusionnée.
3. En cas de conflit, ne pas forcer : prévenir l'équipe.

Messages de commit : courts, au présent, utiles (« Écran Comptes : liste et recherche »).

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

Noms à compléter par l'équipe (P1 à P5).
