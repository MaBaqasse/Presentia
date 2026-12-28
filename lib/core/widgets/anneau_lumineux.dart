import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:presentia/core/widgets/design.dart';

/// Anneau de présence : arc en dégradé, lueur douce et point lumineux.
class AnneauLumineux extends StatelessWidget {
  const AnneauLumineux(this.taux, {super.key, this.taille = 100});
  final double taux;
  final double taille;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: taux),
        duration: const Duration(milliseconds: 1400),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => SizedBox(
          width: taille,
          height: taille,
          child: Boucle(
            duree: const Duration(milliseconds: 1800),
            allerRetour: true,
            builder: (context, t) => CustomPaint(
              painter: _PeintreAnneau(v, t, C.lav, C.carte),
              child: Center(
                child: Text('${(v * 100).round()}%',
                    style: TextStyle(
                        color: C.violetFonce,
                        fontSize: taille * 0.23,
                        fontWeight: FontWeight.w800)),
              ),
            ),
          ),
        ),
      );
}

class _PeintreAnneau extends CustomPainter {
  _PeintreAnneau(this.taux, this.souffle, this.piste, this.fond);
  final double taux;
  final double souffle;
  final Color piste;
  final Color fond;

  @override
  void paint(Canvas canvas, Size size) {
    final epaisseur = size.width * 0.1;
    final centre = size.center(Offset.zero);
    final rayon = (size.width - epaisseur) / 2;
    final zone = Rect.fromCircle(center: centre, radius: rayon);
    const depart = -math.pi / 2;
    final angle = 2 * math.pi * taux.clamp(0.0, 1.0);

    Paint arc(double largeur) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = largeur
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(centre, rayon, arc(epaisseur)..color = piste);
    if (angle <= 0) return;

    canvas.drawArc(
        zone,
        depart,
        angle,
        false,
        arc(epaisseur)
          ..color = const Color(0xFF8B5CF6)
              .withValues(alpha: 0.25 + 0.2 * souffle)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    canvas.drawArc(
        zone,
        depart,
        angle,
        false,
        arc(epaisseur)
          ..shader = const SweepGradient(
            colors: [Color(0xFFC4B5FD), Color(0xFF5B21B6)],
            transform: GradientRotation(depart),
            tileMode: TileMode.mirror,
          ).createShader(zone));

    // Point lumineux au bout de l'arc.
    final bout = centre +
        Offset(math.cos(depart + angle), math.sin(depart + angle)) * rayon;
    canvas.drawCircle(
        bout,
        epaisseur * (0.85 + 0.2 * souffle),
        Paint()..color = const Color(0xFF7C3AED).withValues(alpha: 0.25));
    canvas.drawCircle(
        bout, epaisseur * 0.6, Paint()..color = const Color(0xFF5B21B6));
    canvas.drawCircle(bout, epaisseur * 0.28, Paint()..color = fond);
  }

  @override
  bool shouldRepaint(_PeintreAnneau a) =>
      a.taux != taux || a.souffle != souffle || a.piste != piste;
}
