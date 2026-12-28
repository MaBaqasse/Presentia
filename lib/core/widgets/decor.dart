import 'dart:math';

import 'package:flutter/material.dart';

const degradeViolet = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF7C3AED), Color(0xFF6D28D9), Color(0xFF5B21B6)],
);

/// Fond des en-têtes : dégradé violet et cercles lumineux.
class DegradeEntete extends StatelessWidget {
  const DegradeEntete({super.key});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: Container(
        decoration: const BoxDecoration(gradient: degradeViolet),
        child: const Stack(children: [
          Positioned(top: -40, right: -30, child: Bulle(140, Colors.white24)),
          Positioned(bottom: -50, left: -20, child: Bulle(100, Colors.white10)),
        ]),
      ),
    );
  }
}

class Bulle extends StatelessWidget {
  const Bulle(this.taille, this.couleur, {super.key});

  final double taille;
  final Color couleur;

  @override
  Widget build(BuildContext context) => Container(
        width: taille,
        height: taille,
        decoration: BoxDecoration(shape: BoxShape.circle, color: couleur),
      );
}

/// Fond clair avec des halos qui se déplacent lentement.
class FondAnime extends StatefulWidget {
  const FondAnime({super.key, required this.child});

  final Widget child;

  @override
  State<FondAnime> createState() => _FondAnimeState();
}

class _FondAnimeState extends State<FondAnime>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      Positioned.fill(
        child: RepaintBoundary(
          child: ColoredBox(
            color: const Color(0xFFF5F2FD),
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, __) {
                final t = sin(_c.value * pi);
                return Stack(children: [
                  Positioned(
                      top: 140 + 60 * t,
                      right: -90,
                      child: const Bulle(240, Color(0x22A78BFA))),
                  Positioned(
                      bottom: 40 + 80 * _c.value,
                      left: -80,
                      child: const Bulle(200, Color(0x1F7C3AED))),
                ]);
              },
            ),
          ),
        ),
      ),
      Positioned.fill(child: widget.child),
    ]);
  }
}

/// Halo qui pulse et point qui tourne autour de [child].
class Orbite extends StatefulWidget {
  const Orbite({super.key, required this.child});
  final Widget child;
  @override
  State<Orbite> createState() => _EtatOrbite();
}

class _EtatOrbite extends State<Orbite> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 3))
        ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 210,
        height: 210,
        child: Stack(alignment: Alignment.center, children: [
          ScaleTransition(
            scale: Tween(begin: 0.85, end: 1.15).animate(_c),
            child: FadeTransition(
              opacity: ReverseAnimation(_c),
              child: const Bulle(180, Color(0x557C3AED)),
            ),
          ),
          RotationTransition(
            turns: _c,
            child: const SizedBox(
              width: 188,
              height: 188,
              child: Align(
                alignment: Alignment.topCenter,
                child: Bulle(16, Color(0xFF7C3AED)),
              ),
            ),
          ),
          widget.child,
        ]),
      );
}
