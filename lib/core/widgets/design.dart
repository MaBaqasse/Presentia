import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:presentia/core/theme/mode_sombre.dart';

/// Design commun de Présentia (violet). Rien ici ne touche au fonctionnement.

/// Couleurs du design (claires ou sombres).
class C {
  C._();
  static bool get sombre => ModeSombre.actif.value;
  static Color _choix(int clair, int fonce) =>
      Color(sombre ? fonce : clair);

  static const violet = Color(0xFF7C3AED);
  static Color get violetFonce => _choix(0xFF5B21B6, 0xFFC4B5FD);
  static Color get violetNuit => _choix(0xFF3B1478, 0xFFE4DBFF);
  static Color get texte => _choix(0xFF2E1065, 0xFFF1ECFF);
  static Color get doux => _choix(0xFF7A68A6, 0xFFADA0CF);
  static Color get lav => _choix(0xFFEDE9FE, 0xFF2D2250);
  static Color get trait => _choix(0xFFE6DEFC, 0xFF35295C);
  static Color get fond => _choix(0xFFFFFFFF, 0xFF120D22);
  static Color get carte => _choix(0xFFFFFFFF, 0xFF1D1636);
  static Color get pastille => _choix(0xFFFFFFFF, 0xFF4A3884);
  static Color get erreur => _choix(0xFF7E22CE, 0xFFD8B4FE);
  static Color get erreurFond => _choix(0xFFF3E8FF, 0xFF2E1F4D);
}

const degradeBouton = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF9F67FF), Color(0xFF6D28D9), Color(0xFF45179F)],
);

const degradeEntete = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF9B5CFF), Color(0xFF6D28D9), Color(0xFF3F138F)],
);

/// Halo lumineux des cartes.
List<BoxShadow> get ombreCarte => [
      BoxShadow(
        color: C.violet.withValues(alpha: C.sombre ? 0.30 : 0.22),
        blurRadius: 30,
        offset: const Offset(0, 10),
      ),
      if (!C.sombre)
        const BoxShadow(
            color: Color(0xCCFFFFFF), blurRadius: 8, spreadRadius: 1),
    ];

bool sansAnimation(BuildContext context) =>
    MediaQuery.maybeOf(context)?.disableAnimations ?? false;

/// Animation qui se répète (arrêtée si le téléphone réduit les animations).
class Boucle extends StatefulWidget {
  const Boucle({
    super.key,
    required this.duree,
    required this.builder,
    this.allerRetour = false,
  });

  final Duration duree;
  final bool allerRetour;
  final Widget Function(BuildContext context, double t) builder;

  @override
  State<Boucle> createState() => _BoucleState();
}

class _BoucleState extends State<Boucle> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: widget.duree);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (sansAnimation(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: widget.allerRetour);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, _) => widget.builder(context, _c.value),
      );
}

/// Flottement doux de haut en bas.
class Flottant extends StatelessWidget {
  const Flottant({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Boucle(
        duree: const Duration(milliseconds: 1700),
        allerRetour: true,
        builder: (context, t) => Transform.translate(
          offset: Offset(0, -7 * Curves.easeInOut.transform(t)),
          child: child,
        ),
      );
}

/// Anneau lumineux qui bat autour d'un élément rond.
class Pulsation extends StatelessWidget {
  const Pulsation({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Boucle(
        duree: const Duration(milliseconds: 1800),
        builder: (context, t) => DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: C.violet.withValues(alpha: 0.45 * (1 - t)),
                spreadRadius: 22 * t,
              ),
            ],
          ),
          child: child,
        ),
      );
}

/// Petite secousse à l'apparition (messages d'erreur).
class Secousse extends StatelessWidget {
  const Secousse({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (sansAnimation(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 450),
      child: child,
      builder: (context, v, enfant) => Transform.translate(
        offset: Offset(math.sin(v * math.pi * 6) * 8 * (1 - v), 0),
        child: enfant,
      ),
    );
  }
}

/// Fait entrer un élément (montée + léger zoom), décalé selon [rang].
class Entree extends StatelessWidget {
  const Entree({super.key, required this.child, this.rang = 0});
  final Widget child;
  final int rang;

  @override
  Widget build(BuildContext context) {
    if (sansAnimation(context)) return child;
    final int attente = 90 + 110 * math.min<int>(rang, 6);
    final int total = attente + 500;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(attente / total, 1,
          curve: const Cubic(0.2, 1.25, 0.35, 1)),
      child: child,
      builder: (context, v, enfant) => Opacity(
        opacity: v.clamp(0.0, 1.0).toDouble(),
        child: Transform.translate(
          offset: Offset((rang.isOdd ? 34 : -34) * (1 - v), 38 * (1 - v)),
          child: Transform.scale(scale: 0.92 + 0.08 * v, child: enfant),
        ),
      ),
    );
  }
}

/// Fond clair avec deux taches de lumière qui dérivent lentement.
class DecorP3 extends StatelessWidget {
  const DecorP3({super.key, required this.child});
  final Widget child;

  /// Nappe de couleur qui glisse lentement d'un côté à l'autre.
  Widget _nappe(Color couleur, Duration duree, bool montante) => Boucle(
        duree: duree,
        allerRetour: true,
        builder: (context, t) {
          final v = Curves.easeInOut.transform(t);
          final y = montante ? 1.0 : -1.0;
          final vide = couleur.withValues(alpha: 0);
          return DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(-1.6 + 1.2 * v, -y),
                end: Alignment(0.4 + 1.2 * v, y),
                colors: [vide, couleur, vide, couleur, vide],
                stops: [
                  0,
                  0.18 + 0.14 * v,
                  0.48 + 0.08 * v,
                  0.72 + 0.14 * v,
                  1,
                ],
              ),
            ),
          );
        },
      );

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: C.fond,
        child: Stack(children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: Stack(fit: StackFit.expand, children: [
                  _nappe(
                      C.sombre
                          ? const Color(0xFF2E1C66)
                          : const Color(0xFFD3BEFD),
                      const Duration(seconds: 7),
                      false),
                  _nappe(
                      C.sombre
                          ? const Color(0x80401A6B)
                          : const Color(0xB3F6CBF4),
                      const Duration(seconds: 11),
                      true),
                  _nappe(
                      C.sombre
                          ? const Color(0x66172A6E)
                          : const Color(0x99C7D5FF),
                      const Duration(seconds: 15),
                      false),
                  Faisceau(
                      couleur: C.sombre
                          ? const Color(0x2EA78BFA)
                          : const Color(0xE6FFFFFF)),
                  Etincelles(
                      couleur: C.sombre
                          ? const Color(0xFFD8CCFF)
                          : const Color(0xFF9F75F5)),
                ]),
              ),
            ),
          ),
          // Les écrans posés dessus sont transparents pour laisser voir
          // les lumières.
          Positioned.fill(
            child: Theme(
              data: Theme.of(context)
                  .copyWith(scaffoldBackgroundColor: Colors.transparent),
              child: child,
            ),
          ),
        ]),
      );
}

/// Carte arrondie, dégradé très doux et halo.
class CarteVerre extends StatelessWidget {
  const CarteVerre({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
  });

  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) => Container(
        margin: margin,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: C.sombre
                ? const [Color(0xFF261D49), Color(0xFF1A1332)]
                : const [Color(0xFFFFFFFF), Color(0xFFF5F0FF)],
          ),
          border: Border.all(color: C.sombre ? C.trait : Colors.white),
          boxShadow: ombreCarte,
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: Padding(padding: padding, child: child),
        ),
      );
}

/// Initiales ou icône dans un rond violet ; l'icône seule est dans un carré
/// lavande.
class Halo extends StatelessWidget {
  const Halo({super.key, this.texte, this.icone});
  final String? texte;
  final IconData? icone;

  @override
  Widget build(BuildContext context) => Anneau(
        ecart: 3,
        epaisseur: 2,
        duree: const Duration(seconds: 4),
        child: _halo(),
      );

  Widget _halo() => Boucle(
        duree: const Duration(milliseconds: 2100),
        allerRetour: true,
        builder: (context, t) => Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: C.carte,
            border: Border.all(
                color: C.sombre ? C.trait : Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                  color: C.violet.withValues(alpha: 0.30 + 0.30 * t),
                  blurRadius: 12 + 12 * t,
                  spreadRadius: 2 * t),
            ],
          ),
          child: icone != null
              ? Icon(icone, color: C.violetFonce, size: 22)
              : Text(texte ?? '',
                  style: TextStyle(
                      color: C.violetFonce, fontWeight: FontWeight.w800)),
        ),
      );
}

/// Étiquette de statut.
class Puce extends StatelessWidget {
  const Puce(this.label, {super.key, this.forte = false, this.icone});
  final String label;
  final bool forte;
  final IconData? icone;

  @override
  Widget build(BuildContext context) {
    final couleur = forte ? Colors.white : C.violetFonce;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: sansAnimation(context)
          ? Duration.zero
          : const Duration(milliseconds: 500),
      curve: Curves.easeOutBack,
      builder: (context, v, enfant) =>
          Transform.scale(scale: 0.6 + 0.4 * v, child: enfant),
      child: AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: forte ? C.violet : C.lav,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icone != null) ...[
          Icon(icone, size: 13, color: couleur),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(label,
              style: TextStyle(
                  color: couleur, fontSize: 12, fontWeight: FontWeight.w700)),
        ),
      ]),
    ),
    );
  }
}

/// Reflet de lumière qui passe sur un bouton.
class Reflet extends StatelessWidget {
  const Reflet({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(children: [
          child,
          Positioned.fill(
            child: IgnorePointer(
              child: Boucle(
                duree: const Duration(milliseconds: 3200),
                builder: (context, t) => Align(
                  alignment: Alignment(-3 + 8 * t, 0),
                  child: Container(
                    width: 60,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(colors: [
                        Color(0x00FFFFFF),
                        Color(0x40FFFFFF),
                        Color(0x00FFFFFF),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
      );
}

/// Passe du mode clair au mode sombre.
class BoutonTheme extends StatelessWidget {
  const BoutonTheme({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: C.sombre ? 'Mode clair' : 'Mode sombre',
        style: IconButton.styleFrom(foregroundColor: Colors.white),
        onPressed: ModeSombre.basculer,
        icon: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          transitionBuilder: (child, a) => RotationTransition(
              turns: a, child: ScaleTransition(scale: a, child: child)),
          child: Icon(
            C.sombre ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            key: ValueKey(C.sombre),
          ),
        ),
      );
}

/// En-tête violet à bas arrondi, commun à tous les écrans.
class EnTete extends StatelessWidget implements PreferredSizeWidget {
  const EnTete({
    super.key,
    required this.titre,
    this.sousTitre,
    this.actions,
    this.retour = true,
    this.bas,
    this.avant,
  });

  final String titre;
  final String? sousTitre;
  final List<Widget>? actions;

  /// Élément affiché à gauche du titre.
  final Widget? avant;
  final bool retour;
  final PreferredSizeWidget? bas;

  static const double hauteur = 92;

  @override
  Size get preferredSize =>
      Size.fromHeight(hauteur + (bas?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final revenir =
        retour && (ModalRoute.of(context)?.impliesAppBarDismissal ?? false);
    final sous = sousTitre;
    final onglets = bas;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        clipBehavior: Clip.antiAlias,
        elevation: 6,
        shadowColor: const Color(0xFF5B21B6).withValues(alpha: 0.4),
        borderRadius:
            const BorderRadius.vertical(bottom: Radius.circular(32)),
        child: Stack(children: [
            Positioned.fill(
              child: Boucle(
                duree: const Duration(seconds: 6),
                allerRetour: true,
                builder: (context, t) => DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment(-1 - 0.8 * t, -1),
                      end: Alignment(1 + 0.4 * (1 - t), 1),
                      colors: degradeEntete.colors,
                      stops: [0, 0.35 + 0.35 * t, 1],
                    ),
                  ),
                ),
              ),
            ),
            const Positioned.fill(
              child: IgnorePointer(
                child: Stack(fit: StackFit.expand, children: [
                  Faisceau(couleur: Color(0x40FFFFFF)),
                  Etincelles(couleur: Color(0xFFFFFFFF), nombre: 9),
                ]),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Column(children: [
                SizedBox(
                  height: hauteur,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(children: [
                      if (revenir) ...[
                        IconButton(
                          tooltip: 'Retour',
                          style: IconButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: const Color(0x26FFFFFF),
                            side: const BorderSide(color: Color(0x40FFFFFF)),
                          ),
                          icon: const Icon(Icons.chevron_left),
                          onPressed: () => Navigator.maybePop(context),
                        ),
                        const SizedBox(width: 10),
                      ],
                      if (avant != null) ...[
                        avant!,
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: 1),
                          duration: sansAnimation(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 650),
                          curve: Curves.easeOutCubic,
                          builder: (context, v, enfant) => Opacity(
                            opacity: v,
                            child: Transform.translate(
                              offset: Offset(-36 * (1 - v), 0),
                              child: enfant,
                            ),
                          ),
                          child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(titre,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w800)),
                            if (sous != null && sous.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(sous,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: Color(0xFFDDD6FE), fontSize: 13)),
                            ],
                          ],
                        ),
                        ),
                      ),
                      IconButtonTheme(
                        data: IconButtonThemeData(
                          style: IconButton.styleFrom(
                              foregroundColor: Colors.white),
                        ),
                        child: IconTheme(
                          data: const IconThemeData(color: Colors.white),
                          child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [...?actions, const BoutonTheme()]),
                        ),
                      ),
                    ]),
                  ),
                ),
                if (onglets != null) onglets,
              ]),
            ),
          ]),
      ),
    );
  }
}

/// Rond blanc avec initiales, à droite de l'en-tête.
class AvatarBlanc extends StatelessWidget {
  const AvatarBlanc(this.initiales, {super.key});
  final String initiales;

  @override
  Widget build(BuildContext context) => Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
                color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 4)),
          ],
        ),
        child: Text(initiales,
            style: const TextStyle(
                color: Color(0xFF5B21B6), fontWeight: FontWeight.w800)),
      );
}

/// Élément de la barre du bas.
class Onglet {
  const Onglet(this.icone, this.label, {this.badge = 0});
  final IconData icone;
  final String label;

  /// Nombre affiché sur l'icône (0 = rien).
  final int badge;
}

/// Barre du bas : une bulle lumineuse glisse vers l'onglet choisi.
class BarreNav extends StatelessWidget {
  const BarreNav({
    super.key,
    required this.index,
    required this.onChanged,
    required this.onglets,
    this.libelles = false,
  });

  final int index;
  final ValueChanged<int> onChanged;
  final List<Onglet> onglets;

  /// Affiche le nom sous chaque icône.
  final bool libelles;

  static const double _rond = 48;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: C.carte,
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(32)),
          border: Border.all(color: C.sombre ? C.trait : Colors.white),
          boxShadow: [
            BoxShadow(
                color: C.violet.withValues(alpha: 0.18),
                blurRadius: 26,
                offset: const Offset(0, -6)),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: libelles ? 82 : 72,
            child: LayoutBuilder(builder: (context, contraintes) {
              final largeur = contraintes.maxWidth / onglets.length;
              return Stack(children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 550),
                  curve: Curves.easeOutBack,
                  left: largeur * index + (largeur - _rond) / 2,
                  top: 11,
                  child: Boucle(
                    duree: const Duration(milliseconds: 1500),
                    allerRetour: true,
                    builder: (context, t) => Container(
                      width: _rond,
                      height: _rond,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: degradeBouton,
                        boxShadow: [
                          BoxShadow(
                              color:
                                  C.violet.withValues(alpha: 0.45 + 0.25 * t),
                              blurRadius: 16 + 14 * t,
                              spreadRadius: 2 + 3 * t),
                        ],
                      ),
                    ),
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < onglets.length; i++)
                      Expanded(child: _bouton(i)),
                  ],
                ),
              ]);
            }),
          ),
        ),
      );

  Widget _bouton(int i) {
    final choisi = i == index;
    final o = onglets[i];
    return Semantics(
      button: true,
      selected: choisi,
      label: o.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(i),
        child: Column(children: [
          const SizedBox(height: 11),
          Stack(clipBehavior: Clip.none, children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: _rond,
              height: _rond,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    width: 3,
                    color: choisi
                        ? Colors.transparent
                        : (C.sombre ? C.trait : C.lav)),
              ),
              child: AnimatedScale(
                scale: choisi ? 1.12 : 1,
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutBack,
                child: Icon(o.icone,
                    size: 23, color: choisi ? Colors.white : C.violetFonce),
              ),
            ),
            if (o.badge > 0)
              Positioned(
                right: -2,
                top: -2,
                child: Container(
                  constraints:
                      const BoxConstraints(minWidth: 19, minHeight: 19),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFF9333EA),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: C.carte, width: 2),
                  ),
                  child: Text(o.badge > 9 ? '9+' : '${o.badge}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800)),
                ),
              ),
          ]),
          if (libelles) ...[
            const SizedBox(height: 3),
            Text(o.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: choisi ? C.violetFonce : C.doux,
                    fontSize: 11,
                    fontWeight: FontWeight.w800)),
          ],
        ]),
      ),
    );
  }
}

/// Un choix d'un [SegmentGlissant].
class Segment<T> {
  const Segment(this.valeur, this.label, [this.icone]);
  final T valeur;
  final String label;
  final IconData? icone;
}

/// Sélecteur en pilule dont l'indicateur glisse vers le choix.
/// [onChanged] reçoit la valeur touchée, même si elle est déjà choisie.
class SegmentGlissant<T> extends StatelessWidget {
  const SegmentGlissant({
    super.key,
    required this.segments,
    required this.valeur,
    required this.onChanged,
    this.plein = false,
  });

  final List<Segment<T>> segments;
  final T? valeur;
  final ValueChanged<T> onChanged;

  /// Indicateur violet (au lieu de blanc).
  final bool plein;

  @override
  Widget build(BuildContext context) {
    final choisi = segments.indexWhere((s) => s.valeur == valeur);
    final n = segments.length;
    final x = n < 2 || choisi < 0 ? -1.0 : -1 + 2 * choisi / (n - 1);

    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: C.lav,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Stack(children: [
        Positioned.fill(
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 320),
            curve: const Cubic(0.22, 0.9, 0.28, 1),
            alignment: Alignment(x, 0),
            child: FractionallySizedBox(
              widthFactor: 1 / n,
              heightFactor: 1,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: choisi < 0 ? 0 : 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: plein ? C.violet : C.pastille,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                          color: const Color(0xFF5B21B6).withValues(alpha: 0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 4)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < n; i++) Expanded(child: _bouton(i, choisi)),
          ],
        ),
      ]),
    );
  }

  Widget _bouton(int i, int choisi) {
    final actif = i == choisi;
    final couleur =
        actif ? (plein ? Colors.white : C.violetFonce) : C.doux;
    final icone = segments[i].icone;
    return Semantics(
      button: true,
      selected: actif,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(segments[i].valeur),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (icone != null) ...[
            Icon(icone, size: 17, color: couleur),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(segments[i].label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: couleur,
                    fontSize: 13,
                    fontWeight: FontWeight.w800)),
          ),
        ]),
      ),
    );
  }
}

/// Barre de progression en dégradé qui se remplit.
class Jauge extends StatelessWidget {
  const Jauge(this.valeur, {super.key, this.epaisseur = 10});
  final double valeur;
  final double epaisseur;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: epaisseur,
          width: double.infinity,
          color: C.lav,
          alignment: Alignment.centerLeft,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: valeur.clamp(0.0, 1.0).toDouble()),
            duration: sansAnimation(context)
                ? Duration.zero
                : const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => FractionallySizedBox(
              widthFactor: v,
              heightFactor: 1,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                      colors: [Color(0xFFC4B5FD), Color(0xFF7C3AED)]),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Grand nombre qui « saute » quand il change.
class Compteur extends StatelessWidget {
  const Compteur(this.nombre,
      {super.key, required this.legende, this.couleur});
  final int nombre;
  final String legende;
  final Color? couleur;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: nombre.toDouble()),
        duration: sansAnimation(context)
            ? Duration.zero
            : const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => Text.rich(TextSpan(children: [
          TextSpan(
              text: '${v.round()}',
              style: TextStyle(
                  color: couleur ?? C.violetFonce,
                  fontSize: 28,
                  fontWeight: FontWeight.w800)),
          TextSpan(
              text: ' $legende',
              style: TextStyle(
                  color: couleur == Colors.white
                      ? const Color(0xE6FFFFFF)
                      : C.doux,
                  fontSize: 14,
                  fontWeight: FontWeight.w700)),
        ])),
      );
}

/// Petite case lavande : un nombre et sa légende.
class CaseNombre extends StatelessWidget {
  const CaseNombre(this.valeur, this.legende, {super.key});
  final String valeur;
  final String legende;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: C.lav,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(children: [
          Text(valeur,
              style: TextStyle(
                  color: C.violetFonce,
                  fontSize: 18,
                  fontWeight: FontWeight.w800)),
          Text(legende,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: C.doux, fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
      );
}

/// Bandeau de message (erreur par défaut).
class Bandeau extends StatelessWidget {
  const Bandeau(this.message,
      {super.key, this.icone = Icons.error_outline, this.erreur = true});
  final String message;
  final IconData icone;
  final bool erreur;

  @override
  Widget build(BuildContext context) {
    final couleur = erreur ? C.erreur : C.violetFonce;
    final boite = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: erreur ? C.erreurFond : C.lav,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(children: [
        Boucle(
          duree: const Duration(milliseconds: 900),
          allerRetour: true,
          builder: (context, t) => Transform.scale(
            scale: 0.9 + 0.25 * Curves.easeInOut.transform(t),
            child: Icon(icone, color: couleur),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(message,
              style: TextStyle(color: couleur, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
    return erreur ? Secousse(child: boite) : boite;
  }
}

/// Bande de lumière qui traverse lentement la surface.
class Faisceau extends StatelessWidget {
  const Faisceau({super.key, required this.couleur});
  final Color couleur;

  @override
  Widget build(BuildContext context) => Boucle(
        duree: const Duration(seconds: 5),
        builder: (context, t) => DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-3.5 + 6 * t, -0.8),
              end: Alignment(-1.9 + 6 * t, 0),
              colors: [
                couleur.withValues(alpha: 0),
                couleur,
                couleur.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      );
}

/// Petites étoiles de lumière qui montent en scintillant.
class Etincelles extends StatelessWidget {
  const Etincelles({super.key, required this.couleur, this.nombre = 18});
  final Color couleur;
  final int nombre;

  @override
  Widget build(BuildContext context) => Boucle(
        duree: const Duration(seconds: 24),
        builder: (context, t) => CustomPaint(
          painter: _PeintreEtincelles(t, couleur, nombre),
        ),
      );
}

class _PeintreEtincelles extends CustomPainter {
  _PeintreEtincelles(this.t, this.couleur, this.nombre);
  final double t;
  final Color couleur;
  final int nombre;

  @override
  void paint(Canvas canvas, Size taille) {
    for (var i = 0; i < nombre; i++) {
      final eclat = math.sin(2 * math.pi * (8 * t + i * 0.37));
      if (eclat <= 0) continue;
      final x = ((i * 0.6180339) % 1) * taille.width;
      final y = ((i * 0.2763932 + 0.07 - t) % 1) * taille.height;
      final r = 3 + (i % 3) * 2 * eclat;
      final etoile = Path()
        ..moveTo(x, y - r)
        ..quadraticBezierTo(x, y, x + r, y)
        ..quadraticBezierTo(x, y, x, y + r)
        ..quadraticBezierTo(x, y, x - r, y)
        ..quadraticBezierTo(x, y, x, y - r)
        ..close();
      canvas.drawPath(
          etoile, Paint()..color = couleur.withValues(alpha: 0.85 * eclat));
    }
  }

  @override
  bool shouldRepaint(_PeintreEtincelles ancien) =>
      ancien.t != t || ancien.couleur != couleur;
}

/// Arcs de lumière qui tournent autour d'un élément rond.
class Anneau extends StatelessWidget {
  const Anneau({
    super.key,
    required this.child,
    this.ecart = 12,
    this.epaisseur = 3,
    this.duree = const Duration(seconds: 3),
  });
  final Widget child;
  final double ecart;
  final double epaisseur;
  final Duration duree;

  @override
  Widget build(BuildContext context) => Boucle(
        duree: duree,
        builder: (context, t) => CustomPaint(
          foregroundPainter: _PeintreAnneau(t, ecart, epaisseur, C.violet),
          child: child,
        ),
      );
}

class _PeintreAnneau extends CustomPainter {
  _PeintreAnneau(this.t, this.ecart, this.epaisseur, this.couleur);
  final double t;
  final double ecart;
  final double epaisseur;
  final Color couleur;

  @override
  void paint(Canvas canvas, Size taille) {
    final zone = (Offset.zero & taille).inflate(ecart);
    final trait = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = epaisseur
      ..color = couleur.withValues(alpha: 0.75);
    final depart = 2 * math.pi * t;
    canvas.drawArc(zone, depart, math.pi / 2.2, false, trait);
    canvas.drawArc(zone, depart + math.pi, math.pi / 2.2, false, trait);
  }

  @override
  bool shouldRepaint(_PeintreAnneau ancien) =>
      ancien.t != t || ancien.couleur != couleur;
}

/// Un conseil affiché par [Astuces].
class Astuce {
  const Astuce(this.icone, this.titre, this.detail);
  final IconData icone;
  final String titre;
  final String detail;
}

/// Les conseils défilent un par un : la page reste légère.
class Astuces extends StatelessWidget {
  const Astuces(this.astuces, {super.key});
  final List<Astuce> astuces;

  Widget _ligne(Astuce a) => Row(children: [
        Boucle(
          duree: const Duration(milliseconds: 900),
          allerRetour: true,
          builder: (context, t) => Transform.scale(
            scale: 0.9 + 0.2 * Curves.easeInOut.transform(t),
            child: Icon(a.icone, color: C.violet, size: 30),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(a.titre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: C.texte,
                      fontSize: 15,
                      fontWeight: FontWeight.w800)),
              Text(a.detail,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: C.doux, fontSize: 12)),
            ],
          ),
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    // Animations réduites sur le téléphone : tout est affiché d'un coup.
    if (sansAnimation(context)) {
      return CarteVerre(
        margin: EdgeInsets.zero,
        child: Column(children: [
          for (final a in astuces)
            Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: _ligne(a)),
        ]),
      );
    }
    final n = astuces.length;
    return CarteVerre(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Boucle(
        duree: Duration(seconds: 3 * n),
        builder: (context, t) {
          final i = (t * n).floor() % n;
          return Column(children: [
            SizedBox(
              height: 56,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 450),
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(
                            begin: const Offset(0.25, 0), end: Offset.zero)
                        .animate(a),
                    child: child,
                  ),
                ),
                child:
                    KeyedSubtree(key: ValueKey(i), child: _ligne(astuces[i])),
              ),
            ),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var k = 0; k < n; k++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: k == i ? 22 : 7,
                  height: 5,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: k == i ? C.violet : C.lav,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ]),
          ]);
        },
      ),
    );
  }
}

/// Carte de résumé basse : « 12 / 20 avec photo », une barre et des détails.
class ResumeCompact extends StatelessWidget {
  const ResumeCompact({
    super.key,
    required this.icone,
    required this.nombre,
    required this.total,
    required this.legende,
    this.details = const [],
  });

  final IconData icone;
  final int nombre;
  final int total;
  final String legende;
  final List<String> details;

  @override
  Widget build(BuildContext context) => Column(children: [
        Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: degradeBouton,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icone, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: nombre.toDouble()),
                    duration: sansAnimation(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 700),
                    builder: (context, v, _) =>
                        Text.rich(TextSpan(children: [
                      TextSpan(
                          text: '${v.round()}',
                          style: TextStyle(
                              color: C.violetFonce,
                              fontSize: 19,
                              fontWeight: FontWeight.w800)),
                      TextSpan(
                          text: ' / $total $legende',
                          style: TextStyle(
                              color: C.doux,
                              fontSize: 13,
                              fontWeight: FontWeight.w700)),
                    ])),
                  ),
                  const SizedBox(height: 6),
                  Jauge(total == 0 ? 0 : nombre / total, epaisseur: 6),
                ]),
          ),
        ]),
        if (details.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [for (final d in details) Puce(d)]),
        ],
      ]);
}

/// Main qui fait « coucou », dans un rond blanc.
class Coucou extends StatelessWidget {
  const Coucou({super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: 46,
        height: 46,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: Color(0x80FFFFFF), blurRadius: 16),
          ],
        ),
        child: Boucle(
          duree: const Duration(milliseconds: 2600),
          builder: (context, t) {
            // La main s'agite au début de chaque cycle, puis se repose.
            final angle = t < 0.55
                ? math.sin(t / 0.55 * math.pi * 6) * 0.35
                : 0.0;
            return Transform.rotate(
              angle: angle,
              alignment: const Alignment(0.2, 0.7),
              child: const Icon(Icons.waving_hand,
                  color: Color(0xFF7C3AED), size: 26),
            );
          },
        ),
      );
}
