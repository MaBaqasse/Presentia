"""Remet Firestore dans un état propre pour la démonstration.

    python scripts/preparer_demo.py --confirmer

Ce script :
  1. SUPPRIME les séances, absences et réclamations existantes ;
  2. recrée groupes, modules, affectations et les séances du jour ;
  3. NE CRÉE PAS les comptes ni les empreintes : utilisez l'API /comptes/creer ou
     importer_visages.py (P2), pour que la règle d'unicité et le format des documents
     `visages` soient vérifiés (étape affichée à la fin).

Nécessite backend/cle-firebase.json (ou FIREBASE_CLE). Ne tourne jamais sans --confirmer.
"""

import argparse
import datetime
import os
import sys

import firebase_admin
from firebase_admin import credentials, firestore

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

CLE = os.environ.get("FIREBASE_CLE", "cle-firebase.json")
COLLECTIONS_A_VIDER = ("seances", "absences", "reclamations")

GROUPES = {"g1": {"nom": "G1"}, "g2": {"nom": "G2"}}
MODULES = {
    "m1": {"nom": "Mobile"},
    "m2": {"nom": "Réseaux"},
    "m3": {"nom": "Bases de données"},
    "m4": {"nom": "Génie logiciel"},
}


def vider(db, nom):
    n = 0
    for doc in db.collection(nom).stream():
        doc.reference.delete()
        n += 1
    return n


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--confirmer", action="store_true", help="obligatoire : confirme la suppression")
    p.add_argument("--enseignant", help="uid de l'enseignant de démonstration (créé via /comptes/creer)")
    p.add_argument("--groupe", default="g1", help="groupe des séances du jour (défaut : g1)")
    a = p.parse_args()

    if not a.confirmer:
        print("Ajoutez --confirmer : ce script supprime séances, absences et réclamations.")
        return 1
    if not os.path.isfile(CLE):
        print(f"Clé introuvable : {CLE} (voir FIREBASE_CLE).")
        return 1

    firebase_admin.initialize_app(credentials.Certificate(CLE))
    db = firestore.client()

    for nom in COLLECTIONS_A_VIDER:
        print(f"{nom} : {vider(db, nom)} documents supprimés")

    for id_, data in GROUPES.items():
        db.collection("groupes").document(id_).set(data)
    for id_, data in MODULES.items():
        db.collection("modules").document(id_).set(data)
    print("groupes et modules recréés")

    if a.enseignant:
        aujourdhui = datetime.datetime.now().replace(hour=0, minute=0, second=0, microsecond=0)
        horaires = [("08:30", "10:30", "m1"), ("10:45", "12:45", "m2"), ("14:30", "16:30", "m1")]
        for i, (debut, fin, module) in enumerate(horaires, start=1):
            db.collection("affectations").document(f"demo_a{i}").set(
                {"enseignantId": a.enseignant, "moduleId": module, "groupeId": a.groupe}
            )
            db.collection("seances").document(f"demo_s{i}").set(
                {
                    "moduleId": module,
                    "groupeId": a.groupe,
                    "enseignantId": a.enseignant,
                    "date": aujourdhui,
                    "heureDebut": debut,
                    "heureFin": fin,
                }
            )
        print(f"3 séances du jour créées pour l'enseignant {a.enseignant}")
    else:
        print("Aucun --enseignant donné : pas de séances du jour.")

    print(
        "\nÀ faire maintenant (comptes et empreintes) :\n"
        "  - comptes : via l'application (admin) ou POST /comptes/creer ;\n"
        "  - empreintes du groupe LFW : python importer_visages.py (P2), avec seuil_nettete=60 ;\n"
        "  - ne jamais écrire visages/* à la main."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())