import 'package:flutter/material.dart';

import 'package:presentia/core/widgets/design.dart';

/// Bouton standard de l'application.
/// Exemple : CustomButton(label: 'Se connecter', onPressed: _seConnecter)
/// Options : icon, color (ex. AppColors.accent pour « Appel vocal »,
/// AppColors.absent pour « Désactiver »), outlined, isLoading, fullWidth.
class CustomButton extends StatelessWidget {
  const CustomButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color,
    this.outlined = false,
    this.isLoading = false,
    this.fullWidth = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? color;
  final bool outlined;
  final bool isLoading;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? onTap = isLoading ? null : onPressed;
    final actif = onTap != null || isLoading;
    final c = color;
    final texte = outlined ? (c ?? C.violetFonce) : Colors.white;

    final Widget content = isLoading
        ? SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: texte),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Boucle(
                  duree: const Duration(milliseconds: 800),
                  allerRetour: true,
                  builder: (context, t) => Transform.translate(
                    offset: Offset(0, actif ? 1.5 - 3 * t : 0),
                    child: Icon(icon, size: 20, color: texte),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Flexible(child: Text(label, textAlign: TextAlign.center)),
            ],
          );

    final Widget button = _Appui(
      actif: onTap != null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: actif ? 1 : 0.45,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: outlined ? (c?.withValues(alpha: 0.10) ?? C.lav) : c,
            gradient: outlined || c != null ? null : degradeBouton,
            borderRadius: BorderRadius.circular(16),
            boxShadow: outlined || !actif
                ? null
                : [
                    BoxShadow(
                        color: (c ?? C.violetFonce).withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 8)),
                  ],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 50, minWidth: 64),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: DefaultTextStyle.merge(
                      style: TextStyle(
                          color: texte,
                          fontSize: 16,
                          fontWeight: FontWeight.w800),
                      child: content,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: onTap != null,
      child: fullWidth
          ? SizedBox(width: double.infinity, child: button)
          : button,
    );
  }
}

/// Le bouton s'enfonce légèrement quand on le touche.
class _Appui extends StatefulWidget {
  const _Appui({required this.child, required this.actif});
  final Widget child;
  final bool actif;

  @override
  State<_Appui> createState() => _AppuiState();
}

class _AppuiState extends State<_Appui> {
  bool _appuye = false;

  void _regler(bool v) {
    if (_appuye != v) setState(() => _appuye = v);
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) => _regler(widget.actif),
        onPointerUp: (_) => _regler(false),
        onPointerCancel: (_) => _regler(false),
        child: AnimatedScale(
          scale: _appuye ? 0.96 : 1,
          duration: const Duration(milliseconds: 120),
          child: widget.child,
        ),
      );
}
