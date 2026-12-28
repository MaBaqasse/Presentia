import 'package:flutter/material.dart';
import 'package:presentia/core/widgets/design.dart';

/// Champ de saisie standard (un TextFormField stylé par le thème).
/// Exemple : CustomTextField(label: 'E-mail', controller: _emailCtrl,
///   keyboardType: TextInputType.emailAddress)
/// Avec obscureText: true, un bouton « œil » apparaît pour les mots de passe.
/// Fonctionne dans un Form grâce au paramètre validator.
class CustomTextField extends StatefulWidget {
  const CustomTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.icon,
    this.obscureText = false,
    this.keyboardType,
    this.validator,
    this.onChanged,
    this.maxLines = 1,
    this.enabled = true,
    this.sansEtiquette = false,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final IconData? icon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final int maxLines;
  final bool enabled;

  /// Affiche [label] dans le champ, sans étiquette flottante.
  final bool sansEtiquette;

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField> {
  late bool _hidden;

  @override
  void initState() {
    super.initState();
    _hidden = widget.obscureText;
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _hidden,
      keyboardType: widget.keyboardType,
      validator: widget.validator,
      onChanged: widget.onChanged,
      enabled: widget.enabled,
      maxLines: widget.obscureText ? 1 : widget.maxLines,
      decoration: InputDecoration(
        labelText: widget.sansEtiquette ? null : widget.label,
        hintText: widget.sansEtiquette ? widget.label : widget.hint,
        prefixIcon: widget.icon == null
            ? null
            : Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 10, 6),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: C.lav,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(widget.icon, color: C.violetFonce),
                ),
              ),
        suffixIcon: widget.obscureText
            ? IconButton(
                icon: Icon(_hidden
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _hidden = !_hidden),
              )
            : null,
      ),
    );
  }
}