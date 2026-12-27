import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/services/auth_service.dart';

/// Design « lumière » des écrans de P3. Rien ici ne touche au fonctionnement.
class C {
  C._();
  static const violet = Color(0xFF5B47CF);
  static const violetClair = Color(0xFF6A55D0);
  static const texte = Color(0xFF2F2470);
  static const doux = Color(0xFF574C99);
  static const trait = Color(0x335B47CF);
  static const verre = Color(0xB3FFFFFF);
}

bool _sansAnimation(BuildContext context) =>
    MediaQuery.maybeOf(context)?.disableAnimations ?? false;

ThemeData _theme(ThemeData base) {
  final forme = RoundedRectangleBorder(borderRadius: BorderRadius.circular(27));
  const texteBouton = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
  return base.copyWith(
    colorScheme: base.colorScheme.copyWith(primary: C.violet),
    scaffoldBackgroundColor: Colors.transparent,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: C.violet,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: C.violet,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 50),
        elevation: 6,
        shadowColor: C.violet.withValues(alpha: 0.5),
        shape: forme,
        textStyle: texteBouton,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: C.violet,
        backgroundColor: C.verre,
        side: const BorderSide(color: C.violet),
        minimumSize: const Size(64, 48),
        shape: forme,
        textStyle: texteBouton,
      ),
    ),
  );
}

/// Fond en dégradé avec deux halos de lumière qui se déplacent lentement.
class DecorP3 extends StatelessWidget {
  const DecorP3({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Theme(
        data: _theme(Theme.of(context)),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFD6EAF9), Color(0xFFF5F3FD), Color(0xFFDAD3F4)],
              stops: [0, 0.45, 1],
            ),
          ),
          child: Stack(children: [
            const Positioned.fill(child: IgnorePointer(child: _Lueurs())),
            Positioned.fill(child: child),
          ]),
        ),
      );
}

/// Animation qui se répète (arrêtée si le téléphone réduit les animations).
class Boucle extends StatefulWidget {
  const Boucle(
      {super.key,
      required this.duree,
      required this.builder,
      this.allerRetour = false});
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
    if (_sansAnimation(context)) {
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

class _Lueurs extends StatelessWidget {
  const _Lueurs();

  Widget _halo(double taille) => Container(
        width: taille,
        height: taille,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
              colors: [Color(0xFFFFFFFF), Color(0x00FFFFFF)]),
        ),
      );

  @override
  Widget build(BuildContext context) => Boucle(
        duree: const Duration(seconds: 6),
        allerRetour: true,
        builder: (context, t) => Stack(children: [
          Positioned(
              left: -100 + 90 * t, top: 40 + 70 * t, child: _halo(340)),
          Positioned(
              right: -120 + 80 * t, bottom: 60 + 90 * t, child: _halo(320)),
        ]),
      );
}

/// Fait entrer un élément en glissant, avec un léger décalage selon [rang].
class Entree extends StatelessWidget {
  const Entree({super.key, required this.child, this.rang = 0});
  final Widget child;
  final int rang;

  @override
  Widget build(BuildContext context) {
    if (_sansAnimation(context)) return child;
    final int attente = 120 * math.min<int>(rang, 6);
    final total = attente + 500;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(attente / total, 1, curve: Curves.easeOut),
      child: child,
      builder: (context, v, enfant) => Opacity(
        opacity: v,
        child: Transform.translate(
            offset: Offset(0, 28 * (1 - v)), child: enfant),
      ),
    );
  }
}

/// Carte en verre.
class CarteVerre extends StatelessWidget {
  const CarteVerre(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(14)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: padding,
        decoration: BoxDecoration(
          color: C.verre,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: Colors.white),
          boxShadow: [
            BoxShadow(
                color: C.violet.withValues(alpha: 0.10),
                blurRadius: 18,
                offset: const Offset(0, 6)),
          ],
        ),
        child: child,
      );
}

/// Initiales ou icône entourées de cercles lumineux.
class Halo extends StatelessWidget {
  const Halo({super.key, this.texte, this.icone});
  final String? texte;
  final IconData? icone;

  @override
  Widget build(BuildContext context) => Container(
        width: 50,
        height: 50,
        margin: const EdgeInsets.all(3),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: C.violet,
          border: Border.all(color: const Color(0xFFBDB3F0), width: 4),
          boxShadow: [
            BoxShadow(
                color: C.violet.withValues(alpha: 0.35), blurRadius: 14),
          ],
        ),
        child: icone != null
            ? Icon(icone, color: Colors.white, size: 20)
            : Text(texte ?? '',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
      );
}

/// Étiquette de statut aux couleurs du nouveau design.
class Puce extends StatelessWidget {
  const Puce(this.label, {super.key, this.forte = false});
  final String label;
  final bool forte;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: forte ? C.violet : C.violet.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label,
            style: TextStyle(
                color: forte ? Colors.white : C.texte,
                fontSize: 13,
                fontWeight: FontWeight.w700)),
      );
}

/// Reflet de lumière qui passe sur un bouton.
class Reflet extends StatelessWidget {
  const Reflet({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(27),
        child: Stack(children: [
          child,
          Positioned.fill(
            child: IgnorePointer(
              child: Boucle(
                duree: const Duration(seconds: 3),
                builder: (context, t) => Align(
                  alignment: Alignment(-3 + 8 * t, 0),
                  child: Container(
                    width: 70,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(colors: [
                        Color(0x00FFFFFF),
                        Color(0x66FFFFFF),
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

/// En-tête clair avec titre violet (retour automatique comme avant).
class BarreP3 extends StatelessWidget implements PreferredSizeWidget {
  const BarreP3({
    super.key,
    required this.titre,
    this.sousTitre,
    this.actions,
    this.retour = true,
  });
  final String titre;
  final String? sousTitre;
  final List<Widget>? actions;
  final bool retour;

  @override
  Size get preferredSize => const Size.fromHeight(88);

  @override
  Widget build(BuildContext context) => AppBar(
        toolbarHeight: 88,
        centerTitle: false,
        automaticallyImplyLeading: retour,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titre,
                style: const TextStyle(
                    color: C.violet,
                    fontSize: 24,
                    fontWeight: FontWeight.w800)),
            if (sousTitre != null)
              Text(sousTitre!,
                  style: const TextStyle(color: C.doux, fontSize: 14)),
          ],
        ),
        actions: actions,
      );
}

/// Menu du compte enseignant (même comportement qu'avant).
class MenuCompteP3 extends StatelessWidget {
  const MenuCompteP3({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();
    final nom = auth.utilisateur?.nom ?? 'Haddad';
    final prenom = auth.utilisateur?.prenom ?? 'Rachid';

    return PopupMenuButton<String>(
      tooltip: 'Mon compte',
      position: PopupMenuPosition.under,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      constraints: const BoxConstraints(minWidth: 220),
      onSelected: (_) {
        Navigator.of(context, rootNavigator: true)
            .pushNamedAndRemoveUntil(AppRoutes.login, (r) => false);
        auth.seDeconnecter();
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$nom $prenom',
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: C.texte)),
              const SizedBox(height: 4),
              const Text('Enseignant', style: TextStyle(color: C.doux)),
            ],
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'sortir',
          child: Row(children: [
            Icon(Icons.logout, color: C.texte),
            SizedBox(width: 16),
            Text('Se déconnecter',
                style:
                    TextStyle(fontWeight: FontWeight.w600, color: C.texte)),
          ]),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.only(right: 16),
        child: Halo(texte: '${nom[0]}${prenom[0]}'),
      ),
    );
  }
}

/// Grand bouton rond qui pulse et émet des ondes.
class BoutonOnde extends StatelessWidget {
  const BoutonOnde({super.key, required this.onTap, required this.label});
  final VoidCallback? onTap;
  final String label;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 250,
        height: 250,
        child: Boucle(
          duree: const Duration(milliseconds: 2400),
          builder: (context, t) => Stack(alignment: Alignment.center, children: [
            Container(
              width: 120 + 130 * t,
              height: 120 + 130 * t,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: C.violetClair.withValues(alpha: 1 - t), width: 2),
              ),
            ),
            Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: C.trait),
              ),
            ),
            Transform.scale(
              scale: 1 + 0.06 * math.sin(math.pi * t),
              child: Material(
                color: C.violet,
                shape: const CircleBorder(),
                elevation: 14,
                shadowColor: C.violet,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onTap,
                  child: SizedBox(
                    width: 150,
                    height: 150,
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.videocam,
                              color: Colors.white, size: 34),
                          const SizedBox(height: 6),
                          Text(label,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold)),
                        ]),
                  ),
                ),
              ),
            ),
          ]),
        ),
      );
}

/// Écran d'attente pendant l'analyse : radar et étapes.
class AnalyseVisage extends StatefulWidget {
  const AnalyseVisage({super.key});
  @override
  State<AnalyseVisage> createState() => _AnalyseVisageState();
}

class _AnalyseVisageState extends State<AnalyseVisage> {
  static const _etapes = [
    'Envoi de la vidéo',
    'Détection des visages',
    'Comparaison avec les photos',
  ];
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
    final courante = (_secondes ~/ 8).clamp(0, _etapes.length - 1);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          SizedBox(
            width: 230,
            height: 230,
            child: Stack(alignment: Alignment.center, children: [
              Boucle(
                duree: const Duration(seconds: 3),
                builder: (context, t) => Transform.rotate(
                  angle: 2 * math.pi * t,
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: C.trait),
                      gradient: SweepGradient(colors: [
                        C.violet.withValues(alpha: 0),
                        C.violet.withValues(alpha: 0),
                        C.violet.withValues(alpha: 0.7),
                      ], stops: const [
                        0,
                        0.6,
                        1
                      ]),
                    ),
                  ),
                ),
              ),
              Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: C.verre,
                  border: Border.all(color: Colors.white),
                ),
                child:
                    const Icon(Icons.face_outlined, size: 70, color: C.violet),
              ),
            ]),
          ),
          const SizedBox(height: 28),
          for (var i = 0; i < _etapes.length; i++)
            Entree(
              rang: i * 2,
              child: CarteVerre(
                child: Row(children: [
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i <= courante ? C.violet : C.trait,
                    ),
                    child: i < courante
                        ? const Icon(Icons.check, size: 18, color: Colors.white)
                        : Text('${i + 1}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(_etapes[i],
                        style: TextStyle(
                            color: C.texte,
                            fontWeight: i == courante
                                ? FontWeight.bold
                                : FontWeight.normal)),
                  ),
                ]),
              ),
            ),
          const SizedBox(height: 12),
          Text('Analyse en cours… $_secondes s',
              style: const TextStyle(color: C.doux)),
          const Text('Cela peut prendre une minute.',
              style: TextStyle(color: C.doux, fontSize: 13)),
        ]),
      ),
    );
  }
}

/// Anneau du résultat, qui se dessine à l'arrivée.
class AnneauResultat extends StatelessWidget {
  const AnneauResultat({
    super.key,
    required this.reconnus,
    required this.aVerifier,
    required this.aDecider,
    this.note,
  });
  final String? note;
  final int reconnus;
  final int aVerifier;
  final int aDecider;

  Widget _legende(Color couleur, String texte) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Icon(Icons.circle, size: 11, color: couleur),
          const SizedBox(width: 8),
          Expanded(
            child: Text(texte,
                style: const TextStyle(color: C.texte, fontSize: 14)),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final total = reconnus + aVerifier + aDecider;
    return CarteVerre(
      child: Row(children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: _sansAnimation(context)
              ? Duration.zero
              : const Duration(milliseconds: 1400),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => CustomPaint(
            painter: _Anneau(reconnus, aVerifier, aDecider, v),
            child: SizedBox(
              width: 112,
              height: 112,
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('$reconnus/$total',
                        style: const TextStyle(
                            color: C.texte,
                            fontSize: 24,
                            fontWeight: FontWeight.bold)),
                    const Text('reconnus',
                        style: TextStyle(color: C.doux, fontSize: 12)),
                  ]),
            ),
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _legende(C.violet, '$reconnus reconnus'),
            _legende(const Color(0xFF9C8CE8), '$aVerifier à vérifier'),
            _legende(const Color(0xFFD3CBF5), '$aDecider à décider'),
            if (note != null) ...[
              const Divider(color: C.trait),
              Text(note!,
                  style: const TextStyle(color: C.doux, fontSize: 12)),
            ],
          ]),
        ),
      ]),
    );
  }
}

class _Anneau extends CustomPainter {
  _Anneau(this.a, this.b, this.c, this.avancement);
  final int a, b, c;
  final double avancement;

  @override
  void paint(Canvas canvas, Size size) {
    final zone = (Offset.zero & size).deflate(7);
    final trait = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12;
    final total = a + b + c;
    if (total == 0) {
      canvas.drawArc(
          zone, 0, 2 * math.pi, false, trait..color = const Color(0xFFD3CBF5));
      return;
    }
    var depart = -math.pi / 2;
    final parts = [
      (a, C.violet),
      (b, const Color(0xFF9C8CE8)),
      (c, const Color(0xFFD3CBF5)),
    ];
    for (final (nombre, couleur) in parts) {
      final angle = 2 * math.pi * nombre / total * avancement;
      canvas.drawArc(zone, depart, angle, false, trait..color = couleur);
      depart += angle;
    }
  }

  @override
  bool shouldRepaint(_Anneau o) =>
      o.a != a || o.b != b || o.c != c || o.avancement != avancement;
}
