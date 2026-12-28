import 'package:flutter/material.dart';

import 'package:presentia/core/widgets/design.dart';

/// Barre découpée en cases : une case remplie par absence.
class SegmentsSeuil extends StatelessWidget {
  const SegmentsSeuil(this.valeur, this.total, {super.key});
  final int valeur;
  final int total;

  @override
  Widget build(BuildContext context) => Row(children: [
        for (var i = 0; i < total; i++)
          Expanded(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: 400 + 180 * i),
              curve: Curves.easeOutBack,
              builder: (context, v, _) => Container(
                height: 9,
                margin: EdgeInsets.only(right: i == total - 1 ? 0 : 5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(9),
                  color: C.lav,
                ),
                alignment: Alignment.centerLeft,
                child: i < valeur
                    ? FractionallySizedBox(
                        widthFactor: v.clamp(0.0, 1.0).toDouble(),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(9),
                            gradient: const LinearGradient(colors: [
                              Color(0xFF6D28D9),
                              Color(0xFFD97BF5)
                            ]),
                          ),
                        ),
                      )
                    : null,
              ),
            ),
          ),
      ]);
}
