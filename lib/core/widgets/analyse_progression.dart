import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:presentia/core/widgets/design.dart';

/// Indicateur d'analyse : temps écoulé et étapes, pour qu'on ne croie pas à un blocage.
/// Exemple : body: const AnalyseProgression(etapes: ['Envoi de la vidéo', 'Détection des visages', 'Comparaison'])
class AnalyseProgression extends StatefulWidget {
  const AnalyseProgression({
    super.key,
    this.etapes = const ['Envoi de la vidéo', 'Détection des visages', 'Comparaison avec les photos'],
    this.dureeParEtape = const Duration(seconds: 8),
  });

  final List<String> etapes;
  final Duration dureeParEtape;

  @override
  State<AnalyseProgression> createState() => _AnalyseProgressionState();
}

class _AnalyseProgressionState extends State<AnalyseProgression> {
  late final Timer _timer;
  int _secondes = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _secondes++);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final courante = (_secondes / widget.dureeParEtape.inSeconds)
        .floor()
        .clamp(0, widget.etapes.length - 1);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: const _Scene3D(),
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < widget.etapes.length; i++)
              Entree(
                rang: i,
                child: _etape(i, courante),
              ),
            const SizedBox(height: 14),
            Text('Analyse en cours… $_secondes s',
                style: TextStyle(
                    color: C.doux, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('Cela peut prendre un moment.',
                style: TextStyle(color: C.doux, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _etape(int i, int courante) {
    final active = i <= courante;
    return CarteVerre(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.all(12),
      child: Row(children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? C.violet : C.lav,
          ),
          child: i < courante
              ? const Icon(Icons.check, size: 18, color: Colors.white)
              : Text('${i + 1}',
                  style: TextStyle(
                      color: active ? Colors.white : C.violetFonce,
                      fontWeight: FontWeight.w800)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(widget.etapes[i],
              style: TextStyle(
                  color: C.texte,
                  fontWeight:
                      i == courante ? FontWeight.w800 : FontWeight.w500)),
        ),
      ]),
    );
  }
}

/// Six visages qui tournent en 3D ; celui de devant est repéré.
class _Scene3D extends StatelessWidget {
  const _Scene3D();

  @override
  Widget build(BuildContext context) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          gradient: const RadialGradient(
            center: Alignment(0, -0.25),
            radius: 0.9,
            colors: [Color(0xFF6D28D9), Color(0xFF2A0C63)],
          ),
          boxShadow: [
            BoxShadow(
                color: const Color(0xFF4A1C9E).withValues(alpha: 0.4),
                blurRadius: 30,
                offset: const Offset(0, 14)),
          ],
        ),
        child: AspectRatio(
          aspectRatio: 660 / 680,
          child: Boucle(
            // Un tour complet : 6 visages de 2,6 secondes.
            duree: const Duration(milliseconds: 15600),
            builder: (context, t) =>
                CustomPaint(painter: _PeintreScene(t)),
          ),
        ),
      );
}

class _Tete {
  const _Tete(this.x, this.y, this.z, this.k, this.a);
  final double x, y, z, k, a;
}

class _PeintreScene extends CustomPainter {
  _PeintreScene(this.t);
  final double t; // 0 à 1 : un tour complet

  static const _points = [
    Offset(-36, -68), Offset(36, -68), Offset(-30, -32), Offset(30, -32),
    Offset(0, -6), Offset(-22, 20), Offset(22, 20), Offset(0, 46),
  ];
  static const _liens = [
    [0, 1], [0, 2], [1, 3], [2, 3], [0, 3], [2, 4], [3, 4],
    [2, 5], [3, 6], [4, 5], [4, 6], [5, 6], [5, 7], [6, 7],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 660);
    const tour = 2 * math.pi;
    final pas = t * 6;
    final n = pas.floor();
    final f = pas - n;
    final m = math.min(1.0, f / 0.32);
    final rotation = (n - 1 + m * m * (3 - 2 * m)) * tour / 6;
    final repere = ((f - 0.32) / 0.18).clamp(0.0, 1.0).toDouble();

    Paint trait(Color c, double l) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = l
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Sol en perspective.
    for (var i = 0; i < 5; i++) {
      final u = (t * 5 + i / 5) % 1;
      canvas.drawOval(
          Rect.fromCenter(
              center: const Offset(330, 540),
              width: 2 * (60 + u * 300),
              height: 2 * (14 + u * 92)),
          trait(Color.fromRGBO(216, 180, 254, 0.55 * (1 - u)), 2.5));
    }
    for (var i = 0; i < 16; i++) {
      final a = i * math.pi / 8 + t * math.pi;
      canvas.drawLine(
          Offset(330 + math.cos(a) * 60, 540 + math.sin(a) * 14),
          Offset(330 + math.cos(a) * 360, 540 + math.sin(a) * 108),
          trait(const Color.fromRGBO(216, 180, 254, 0.14), 1.5));
    }
    // Particules qui montent.
    for (var i = 0; i < 34; i++) {
      final x = (i * 197 % 660).toDouble();
      final y = 660 - ((i * 83 + t * 660 * 2) % 660);
      canvas.drawCircle(Offset(x, y), 1.5 + i % 3,
          Paint()..color = Color.fromRGBO(255, 255, 255, 0.12 + i % 5 * 0.07));
    }

    final tetes = [
      for (var i = 0; i < 6; i++)
        () {
          final a = i * tour / 6 - rotation;
          final z = math.cos(a);
          return _Tete(330 + math.sin(a) * 235, 315 + z * 42, z,
              0.5 + (z + 1) * 0.33, a);
        }()
    ]..sort((a, b) => a.z.compareTo(b.z));

    for (final c in tetes) {
      final devant = c.z > 0.93;
      final l = devant ? repere : 0.0;
      final opacite = (0.3 + (c.z + 1) * 0.35).clamp(0.0, 1.0).toDouble();
      canvas.save();
      canvas.translate(c.x, c.y);
      canvas.scale(c.k * (0.45 + 0.55 * math.cos(c.a * 0.6).abs()), c.k);
      final carte = RRect.fromRectAndRadius(
          const Rect.fromLTWH(-105, -140, 210, 280),
          const Radius.circular(34));
      canvas.drawRRect(
          carte,
          Paint()
            ..color = Color.fromRGBO(190, 150, 255, 0.24 * opacite));
      canvas.drawRRect(
          carte, trait(Color.fromRGBO(233, 213, 255, 0.6 * opacite), 2.5));
      canvas.save();
      canvas.clipRRect(carte);
      final buste = Paint()
        ..color = (devant ? const Color(0xFFC9A2FF) : const Color(0xFF9D6CF0))
            .withValues(alpha: opacite);
      canvas.drawOval(
          Rect.fromCenter(
              center: const Offset(0, -10), width: 120, height: 156),
          buste);
      canvas.drawOval(
          Rect.fromCenter(
              center: const Offset(0, 162), width: 200, height: 152),
          buste);
      canvas.restore();

      if (l > 0) {
        final e = 1 + (1 - l) * 0.45;
        for (final lien in _liens) {
          canvas.drawLine(_points[lien[0]], _points[lien[1]],
              trait(Color.fromRGBO(255, 255, 255, 0.75 * l), 1.6));
        }
        for (var i = 0; i < _points.length; i++) {
          final r = 4 + math.sin(t * tour * 14 + i) * 1.2;
          canvas.drawCircle(_points[i], r + 5,
              Paint()..color = Color.fromRGBO(240, 171, 252, 0.4 * l));
          canvas.drawCircle(_points[i], r,
              Paint()..color = Color.fromRGBO(255, 255, 255, l));
        }
        final coin = trait(Color.fromRGBO(245, 184, 255, l), 7);
        for (final sx in const [-1.0, 1.0]) {
          for (final sy in const [-1.0, 1.0]) {
            final x = sx * 82 * e;
            final y = (sy * 102 - 10) * e;
            canvas.drawPath(
                Path()
                  ..moveTo(x, y - sy * 34)
                  ..lineTo(x, y)
                  ..lineTo(x - sx * 34, y),
                coin);
          }
        }
        final balayage = -105 + (math.sin(t * tour * 8) + 1) / 2 * 190;
        final zone = Rect.fromLTWH(-82, balayage - 50, 164, 50);
        canvas.drawRect(
            zone,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0x00F0ABFC),
                  Color.fromRGBO(240, 171, 252, 0.45 * l),
                ],
              ).createShader(zone));
        canvas.drawLine(Offset(-82, balayage), Offset(82, balayage),
            trait(Color.fromRGBO(255, 255, 255, l), 3));
      }
      canvas.restore();
    }

    void etiquette(String texte, double y, double opacite) {
      final p = TextPainter(
        text: TextSpan(
            text: texte,
            style: TextStyle(
                color: Color.fromRGBO(74, 28, 158, opacite),
                fontSize: 26,
                fontWeight: FontWeight.w700)),
        textDirection: TextDirection.ltr,
      )..layout();
      final w = p.width + 56;
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(330 - w / 2, y, w, 52),
              const Radius.circular(26)),
          Paint()..color = Color.fromRGBO(255, 255, 255, 0.95 * opacite));
      p.paint(canvas, Offset(330 - p.width / 2, y + 26 - p.height / 2));
    }

    etiquette('Détection des visages…', 26, 1);
    if (repere > 0) etiquette('Visage repéré', 598, repere);
  }

  @override
  bool shouldRepaint(_PeintreScene a) => a.t != t;
}
