import 'package:flutter/material.dart';

import 'package:presentia/core/widgets/design.dart';

/// Un nombre animé et sa légende, sans fond.
class ChiffreCle extends StatelessWidget {
  const ChiffreCle(this.valeur, this.legende, {super.key});
  final int valeur;
  final String legende;

  @override
  Widget build(BuildContext context) => Column(children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: valeur.toDouble()),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => Text('${v.round()}',
              style: TextStyle(
                  color: C.violetFonce,
                  fontSize: 26,
                  fontWeight: FontWeight.w800)),
        ),
        Text(legende,
            textAlign: TextAlign.center,
            style: TextStyle(
                color: C.doux, fontSize: 12, fontWeight: FontWeight.w700)),
      ]);
}
