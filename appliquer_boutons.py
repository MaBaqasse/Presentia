"""Branche les deux boutons sans toucher au design. À lancer depuis Presentia/."""
import re
import sys
from pathlib import Path

SEANCES = Path("lib/screens/enseignant/seances_screen.dart")
VALIDATION = Path("lib/screens/enseignant/validation_appel_screen.dart")
IMPORT = "import 'package:presentia/screens/enseignant/nouvelle_seance.dart';"

AJOUT = "  Future<void> _ajouterSeance() => ouvrirNouvelleSeance(context);"

MARQUER = """  void _marquerAutresAbsents() {
    final messager = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    final lignes = _args!.lignes;
    if (List.generate(lignes.length, _idDe).contains(null)) {
      messager.showSnackBar(const SnackBar(
          content: Text("Choisissez d'abord l'étudiant des lignes non identifiées.")));
      return;
    }
    final decides = <String, StatutAbsence>{};
    for (var i = 0; i < lignes.length; i++) {
      final d = _decision(i);
      if (d != null) decides[_idDe(i)!] = d;
    }
    var marques = 0;
    setState(() {
      for (var i = 0; i < lignes.length; i++) {
        // Une ligne « à vérifier » reste à la main de l'enseignant.
        if (_decision(i) == null && lignes[i].etat.name != 'aVerifier') {
          _choix[i] = decides[_idDe(i)] ?? StatutAbsence.absent;
          marques++;
        }
      }
    });
    messager.showSnackBar(SnackBar(
        content: Text(marques == 0
            ? 'Aucune ligne à compléter.'
            : '$marques ligne(s) complétée(s).')));
  }"""


def fin_methode(s, i):
    """Position juste après la méthode dont le corps commence à i ({ ou =>)."""
    jeton = re.compile(r"""//[^\n]*|/\*.*?\*/|'(?:\\.|[^'\\\n])*'|"(?:\\.|[^"\\\n])*"|[(){}\[\];]""", re.S)
    fleche = s.startswith("=>", i)
    niveau = 0
    for m in jeton.finditer(s, i):
        c = m.group()
        if c in ("(", "{", "["):
            niveau += 1
        elif c in (")", "}", "]"):
            niveau -= 1
            if niveau == 0 and c == "}" and not fleche:
                return m.end()
        elif c == ";" and niveau == 0 and fleche:
            return m.end()
    raise SystemExit("Fin de méthode introuvable : rien n'a été modifié.")


def remplacer(s, nom, nouveau, fichier):
    motif = rf"^[ \t]*(?:Future<void>|void)[ \t]+{nom}[ \t]*\([^)]*\)\s*(?:async\s*)?(?=\{{|=>)"
    m = re.search(motif, s, re.M)
    if not m:
        raise SystemExit(f"{nom} introuvable dans {fichier} : rien n'a été modifié.\n"
                         "Envoie-moi ce fichier.")
    return s[:m.start()] + nouveau + s[fin_methode(s, m.end()):]


def main():
    for f in (SEANCES, VALIDATION):
        if not f.exists():
            raise SystemExit(f"{f} introuvable : lance la commande dans le dossier Presentia.")
    avant = {f: f.read_bytes().decode("utf-8") for f in (SEANCES, VALIDATION)}
    s, v = (avant[f].replace("\r\n", "\n") for f in (SEANCES, VALIDATION))

    s = remplacer(s, "_ajouterSeance", AJOUT, SEANCES)
    if IMPORT not in s:
        i = s.index("import ")
        s = s[:i] + IMPORT + "\n" + s[i:]

    manquants = [n for n in ("_args", "_idDe", "_decision", "_choix")
                 if not re.search(rf"\b{n}\b", v)]
    if manquants:
        raise SystemExit(f"{VALIDATION} est différent ({', '.join(manquants)} absent) : "
                         "rien n'a été modifié. Envoie-moi ce fichier.")
    v = remplacer(v, "_marquerAutresAbsents", MARQUER, VALIDATION)

    sauvegarde = Path("sauvegarde_boutons")
    sauvegarde.mkdir(exist_ok=True)
    for f, nouveau in ((SEANCES, s), (VALIDATION, v)):
        copie = sauvegarde / f.name
        if not copie.exists():
            copie.write_bytes(avant[f].encode("utf-8"))
        if "\r\n" in avant[f]:
            nouveau = nouveau.replace("\n", "\r\n")
        f.write_bytes(nouveau.encode("utf-8"))
    print("OK : les deux boutons sont branchés.")
    if len(re.findall(r"\b_marquerAutresAbsents\b", v)) < 2:
        print("ATTENTION : aucun bouton n'appelle _marquerAutresAbsents. Envoie-moi",
              VALIDATION)


if __name__ == "__main__":
    sys.stdout.reconfigure(errors="replace")
    main()
