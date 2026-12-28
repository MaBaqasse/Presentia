import 'package:flutter/material.dart';

import 'package:presentia/core/widgets/anneau_lumineux.dart';
import 'package:presentia/core/widgets/chiffre_cle.dart';
import 'package:presentia/core/widgets/segments_seuil.dart';
import 'package:presentia/core/widgets/design.dart';
import 'package:presentia/services/suivi_service.dart';

/// Résumé en haut de l'accueil étudiant.
class ResumePresence extends StatelessWidget {
  const ResumePresence(this.bilans, {super.key});
  final Map<String, Bilan> bilans;

  @override
  Widget build(BuildContext context) {
    var total = 0, absences = 0;
    for (final b in bilans.values) {
      total += b.total;
      absences += b.absences;
    }
    final taux = total == 0 ? 1.0 : (total - absences) / total;
    final alertes = bilans.values.where((b) => b.aSurveiller).length;
    return CarteVerre(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
      child: Column(children: [
        AnneauLumineux(taux, taille: 144),
        const SizedBox(height: 10),
        Text('Ma présence',
            style: TextStyle(
                color: C.texte, fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: ChiffreCle(total - absences, 'présences')),
          Expanded(child: ChiffreCle(absences, 'absences')),
          Expanded(child: ChiffreCle(alertes, 'alertes')),
        ]),
      ]),
    );
  }
}

/// Les modules, un par ligne.
class ListeModules extends StatelessWidget {
  const ListeModules(this.bilans, {super.key});
  final Map<String, Bilan> bilans;

  @override
  Widget build(BuildContext context) {
    final modules = bilans.keys.toList()..sort();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
        child: Text('Mes modules',
            style: TextStyle(
                color: C.texte, fontSize: 17, fontWeight: FontWeight.w800)),
      ),
      for (var i = 0; i < modules.length; i++)
        Entree(
          rang: i + 1,
          child: _LigneModule(modules[i], bilans[modules[i]]!),
        ),
    ]);
  }
}

class _LigneModule extends StatelessWidget {
  const _LigneModule(this.module, this.bilan);
  final String module;
  final Bilan bilan;

  @override
  Widget build(BuildContext context) => CarteVerre(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Halo(icone: Icons.menu_book_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(module,
                        style: TextStyle(
                            color: C.texte, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(bilan.resume,
                        style: TextStyle(color: C.doux, fontSize: 13)),
                    Text(
                        'Présent à ${bilan.total - bilan.absences} '
                        'séance${bilan.total - bilan.absences > 1 ? 's' : ''} '
                        'sur ${bilan.total}',
                        style: TextStyle(color: C.doux, fontSize: 13)),
                  ]),
            ),
            const SizedBox(width: 8),
            Column(children: [
              Text('${bilan.pourcentage}%',
                  style: TextStyle(
                      color: C.violetFonce,
                      fontSize: 20,
                      fontWeight: FontWeight.w800)),
              Text('présence',
                  style: TextStyle(color: C.doux, fontSize: 11)),
            ]),
          ]),
          const SizedBox(height: 12),
          SegmentsSeuil(bilan.absences, seuilAbsences),
          if (bilan.aSurveiller) ...[
            const SizedBox(height: 10),
            Pulsation(
              child: Puce(bilan.alerte,
                  forte: true, icone: Icons.warning_amber_rounded),
            ),
          ],
        ]),
      );
}

/// Anneau animé du taux de présence.
class AnneauTaux extends StatelessWidget {
  const AnneauTaux(this.taux, {super.key, this.taille = 64});
  final double taux;
  final double taille;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: taux),
        duration: const Duration(milliseconds: 1200),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => SizedBox(
          width: taille,
          height: taille,
          child: Stack(fit: StackFit.expand, children: [
            CircularProgressIndicator(
              value: v,
              strokeWidth: 7,
              strokeCap: StrokeCap.round,
              color: C.violet,
              backgroundColor: C.lav,
            ),
            Center(
              child: Text('${(v * 100).round()}%',
                  style: TextStyle(
                      color: C.violetFonce,
                      fontSize: 14,
                      fontWeight: FontWeight.w800)),
            ),
          ]),
        ),
      );
}
