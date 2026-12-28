import 'package:flutter/material.dart';

import 'package:presentia/core/widgets/chiffre_cle.dart';
import 'package:presentia/core/widgets/design.dart';
import 'package:presentia/screens/etudiant/carte_suivi.dart';

/// Haut de la feuille d'appel : anneau de présence et exports.
class CarteFeuille extends StatelessWidget {
  const CarteFeuille({
    super.key,
    required this.presents,
    required this.total,
    required this.onPdf,
    required this.onCsv,
  });
  final int presents;
  final int total;
  final VoidCallback onPdf;
  final VoidCallback onCsv;

  @override
  Widget build(BuildContext context) => CarteVerre(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Row(children: [
            AnneauTaux(total == 0 ? 0 : presents / total, taille: 82),
            const SizedBox(width: 14),
            Expanded(child: ChiffreCle(presents, 'présents')),
            Expanded(child: ChiffreCle(total - presents, 'absents')),
          ]),
          const SizedBox(height: 16),
          _BarrePresence(total == 0 ? 0 : presents / total),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _export('PDF', Icons.picture_as_pdf_outlined, onPdf)),
            const SizedBox(width: 12),
            Expanded(child: _export('CSV', Icons.table_chart_outlined, onCsv)),
          ]),
        ]),
      );

  Widget _export(String label, IconData icone, VoidCallback onTap) =>
      TextButton.icon(
        style: TextButton.styleFrom(
          foregroundColor: C.violetFonce,
          side: BorderSide(color: C.trait),
          shape: const StadiumBorder(),
        ),
        icon: Icon(icone, size: 18),
        label:
            Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
        onPressed: onTap,
      );
}

/// Bouton rond entouré d'une onde.
class BoutonRond extends StatelessWidget {
  const BoutonRond({
    super.key,
    required this.icone,
    required this.label,
    required this.onPressed,
    this.plein = false,
  });
  final IconData icone;
  final String label;
  final VoidCallback onPressed;
  final bool plein;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: label,
        child: SizedBox(
          width: 58,
          height: 58,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(
              child: IgnorePointer(
                child: Boucle(
                  duree: const Duration(milliseconds: 2200),
                  builder: (context, t) => Transform.scale(
                    scale: 0.95 + 0.4 * t,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            width: 2,
                            color: C.violet.withValues(alpha: 0.7 * (1 - t))),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: Ink(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: plein ? null : C.carte,
                    gradient: plein
                        ? const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF9B63F5), Color(0xFF4A1C9E)])
                        : null,
                    boxShadow: [
                      BoxShadow(
                          color: C.violet.withValues(alpha: 0.4),
                          blurRadius: 18,
                          offset: const Offset(0, 6)),
                    ],
                  ),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onPressed,
                    child: Icon(icone,
                        size: 27,
                        color: plein ? Colors.white : C.violetFonce),
                  ),
                ),
              ),
            ),
          ]),
        ),
      );
}

/// Barre de présence : dégradé lumineux, reflet qui passe et curseur.
class _BarrePresence extends StatelessWidget {
  const _BarrePresence(this.taux);
  final double taux;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: taux),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => LayoutBuilder(
          builder: (context, contraintes) {
            final largeur = contraintes.maxWidth;
            final rempli = 20 + (largeur - 20) * v.clamp(0.0, 1.0);
            return SizedBox(
              height: 20,
              child: Stack(children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 3,
                  bottom: 3,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                        color: C.lav,
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                Positioned(
                  left: 0,
                  top: 3,
                  bottom: 3,
                  width: rempli,
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(
                          colors: [Color(0xFF6D28D9), Color(0xFFD97BF5)]),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x668B5CF6),
                            blurRadius: 12,
                            offset: Offset(0, 3)),
                      ],
                    ),
                    child: Boucle(
                      duree: const Duration(milliseconds: 2400),
                      builder: (context, t) => Align(
                        alignment: Alignment(-2 + 4 * t, 0),
                        child: const SizedBox(
                          width: 60,
                          height: double.infinity,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: [
                                Color(0x00FFFFFF),
                                Color(0x77FFFFFF),
                                Color(0x00FFFFFF),
                              ]),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: rempli - 20,
                  width: 20,
                  height: 20,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.fromBorderSide(
                          BorderSide(color: Color(0xFF8B5CF6), width: 5)),
                      boxShadow: [
                        BoxShadow(color: Color(0x888B5CF6), blurRadius: 10)
                      ],
                    ),
                  ),
                ),
              ]),
            );
          },
        ),
      );
}
