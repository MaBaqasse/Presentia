import 'package:flutter/material.dart';

import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/widgets/decor.dart';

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
    final c = color;
    final VoidCallback? onTap = isLoading ? null : onPressed;

    final Widget content = isLoading
        ? SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: outlined ? (c ?? AppColors.primary) : Colors.white,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20),
                const SizedBox(width: 8),
              ],
              Flexible(child: Text(label, textAlign: TextAlign.center)),
            ],
          );

    final Widget button = outlined
        ? OutlinedButton(
            onPressed: onTap,
            style: c == null
                ? null
                : OutlinedButton.styleFrom(
                    foregroundColor: c,
                    side: BorderSide(color: c),
                  ),
            child: content,
          )
        : ElevatedButton(
            onPressed: onTap,
            style: c != null
                ? ElevatedButton.styleFrom(backgroundColor: c)
                : onTap == null
                    ? null
                    : ElevatedButton.styleFrom(
                        backgroundBuilder: (_, __, enfant) => Ink(
                          decoration:
                              const BoxDecoration(gradient: degradeViolet),
                          child: enfant,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                      ),
            child: content,
          );

    return fullWidth ? SizedBox(width: double.infinity, child: button) : button;
  }
}