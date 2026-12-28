import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:presentia/core/widgets/design.dart';

String _deux(int n) => '$n'.padLeft(2, '0');

/// Grande carte « Début » ou « Fin » : la toucher ouvre le cadran.
class CarteHeure extends StatelessWidget {
  const CarteHeure({
    super.key,
    required this.titre,
    required this.heure,
    required this.onTap,
    this.pleine = false,
  });
  final String titre;
  final String heure;
  final VoidCallback? onTap;
  final bool pleine;

  @override
  Widget build(BuildContext context) {
    final texte = pleine ? Colors.white : C.violetFonce;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: pleine
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF9B63F5), Color(0xFF4A1C9E)])
              : null,
          color: pleine ? null : C.lav,
          boxShadow: [
            BoxShadow(
                color: C.violet.withValues(alpha: pleine ? 0.4 : 0.15),
                blurRadius: 18,
                offset: const Offset(0, 8)),
          ],
        ),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.schedule, size: 16, color: texte),
            const SizedBox(width: 5),
            Text(titre,
                style: TextStyle(color: texte, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 4),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (enfant, a) =>
                ScaleTransition(scale: a, child: enfant),
            child: Text(heure,
                key: ValueKey(heure),
                style: TextStyle(
                    color: texte,
                    fontSize: 30,
                    fontWeight: FontWeight.w800)),
          ),
        ]),
      ),
    );
  }
}

/// Cadran 24 h : on choisit l'heure, puis les minutes (de 5 en 5).
Future<TimeOfDay?> choisirHeureCadran(
  BuildContext context, {
  required TimeOfDay initiale,
  required String titre,
}) =>
    showDialog<TimeOfDay>(
      context: context,
      builder: (_) => _Cadran(initiale: initiale, titre: titre),
    );

class _Cadran extends StatefulWidget {
  const _Cadran({required this.initiale, required this.titre});
  final TimeOfDay initiale;
  final String titre;
  @override
  State<_Cadran> createState() => _CadranState();
}

class _CadranState extends State<_Cadran> {
  static const double _taille = 260;
  late int _h = widget.initiale.hour;
  late int _m = widget.initiale.minute;
  bool _minutes = false;

  void _viser(Offset p) {
    final dx = p.dx - _taille / 2, dy = p.dy - _taille / 2;
    final i = ((math.atan2(dx, -dy) / (math.pi / 6)).round() + 12) % 12;
    final dedans = math.sqrt(dx * dx + dy * dy) < 87;
    setState(() {
      if (_minutes) {
        _m = i * 5;
      } else {
        _h = i + (dedans ? 12 : 0);
      }
    });
  }

  Widget _chiffre(String valeur, bool actif, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: actif ? C.violet : C.lav,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(valeur,
              style: TextStyle(
                  color: actif ? Colors.white : C.doux,
                  fontSize: 36,
                  fontWeight: FontWeight.w800)),
        ),
      );

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: C.carte,
        insetPadding: const EdgeInsets.all(20),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(widget.titre,
                style: TextStyle(
                    color: C.texte,
                    fontSize: 17,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Row(mainAxisSize: MainAxisSize.min, children: [
              _chiffre(_deux(_h), !_minutes,
                  () => setState(() => _minutes = false)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(':',
                    style: TextStyle(color: C.texte, fontSize: 34)),
              ),
              _chiffre(_deux(_m), _minutes,
                  () => setState(() => _minutes = true)),
            ]),
            const SizedBox(height: 16),
            Listener(
              onPointerDown: (e) => _viser(e.localPosition),
              onPointerMove: (e) => _viser(e.localPosition),
              onPointerUp: (_) {
                if (!_minutes) setState(() => _minutes = true);
              },
              // Absorbe le glissement pour que la fenêtre ne défile pas.
              child: GestureDetector(
                onVerticalDragUpdate: (_) {},
                onHorizontalDragUpdate: (_) {},
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(_minutes),
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutBack,
                  builder: (context, v, _) => CustomPaint(
                    size: const Size(_taille, _taille),
                    painter: _PeintreCadran(_h, _m, _minutes, v),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: TextButton(
                  style: TextButton.styleFrom(
                      backgroundColor: C.lav,
                      foregroundColor: C.violetFonce,
                      shape: const StadiumBorder()),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Annuler'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextButton(
                  style: TextButton.styleFrom(
                      backgroundColor: C.violet,
                      foregroundColor: Colors.white,
                      shape: const StadiumBorder()),
                  onPressed: () =>
                      Navigator.pop(context, TimeOfDay(hour: _h, minute: _m)),
                  child: const Text('OK'),
                ),
              ),
            ]),
          ]),
        ),
      );
}

class _PeintreCadran extends CustomPainter {
  _PeintreCadran(this.h, this.m, this.minutes, this.avance);
  final int h;
  final int m;
  final bool minutes;
  final double avance;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    Offset pos(double i, double r) => centre +
        Offset(r * math.sin(i * math.pi / 6), -r * math.cos(i * math.pi / 6));

    canvas.drawCircle(centre, 128, Paint()..color = C.lav);
    canvas.drawCircle(
        centre,
        128,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = C.violet.withValues(alpha: 0.35));

    final valeur = minutes ? m / 5 : (h % 12).toDouble();
    final rayon = !minutes && h >= 12 ? 70.0 : 104.0;
    final bout = pos(valeur * avance, rayon);
    canvas.drawLine(
        centre,
        bout,
        Paint()
          ..color = C.violet
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round);
    canvas.drawCircle(centre, 6, Paint()..color = C.violet);
    canvas.drawCircle(
        bout, 25, Paint()..color = C.violet.withValues(alpha: 0.22));
    canvas.drawCircle(bout, 18, Paint()..color = C.violet);

    void ecrire(String texte, Offset o, bool choisi, double corps) {
      final t = TextPainter(
        text: TextSpan(
            text: texte,
            style: TextStyle(
                color: choisi ? Colors.white : C.texte,
                fontSize: corps,
                fontWeight: FontWeight.w800)),
        textDirection: TextDirection.ltr,
      )..layout();
      t.paint(canvas, o - Offset(t.width / 2, t.height / 2));
    }

    for (var i = 0; i < 12; i++) {
      final j = i.toDouble();
      if (minutes) {
        ecrire(_deux(i * 5), pos(j, 104), m == i * 5, 15);
      } else {
        ecrire(i == 0 ? '00' : '$i', pos(j, 104), h == i, 15);
        ecrire('${i + 12}', pos(j, 70), h == i + 12, 12);
      }
    }
  }

  @override
  bool shouldRepaint(_PeintreCadran a) =>
      a.h != h || a.m != m || a.minutes != minutes || a.avance != avance;
}
