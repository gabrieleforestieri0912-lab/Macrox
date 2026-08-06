import 'package:flutter/material.dart';
import '../theme/colors.dart';

/// Pulsante freccia indietro usato nelle schermate di autenticazione.
class AuthBackButton extends StatelessWidget {
  final VoidCallback onTap;

  const AuthBackButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: const Padding(
        padding: EdgeInsets.all(8),
        child: Text(
          '‹',
          style: TextStyle(fontSize: 28, color: AppColors.textPrimary, height: 1),
        ),
      ),
    );
  }
}

/// Etichetta dei campi di input nelle schermate di autenticazione.
class AuthFieldLabel extends StatelessWidget {
  final String text;

  const AuthFieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
      ),
    );
  }
}

/// Campo di input con icona e toggle opzionale (es. password).
class AuthInputField extends StatelessWidget {
  final TextEditingController controller;
  final String icon;
  final String hint;
  final bool obscure;
  final String? suffix;
  final VoidCallback? onSuffixTap;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;

  const AuthInputField({
    super.key,
    required this.controller,
    required this.icon,
    required this.hint,
    this.obscure = false,
    this.suffix,
    this.onSuffixTap,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.sentences,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8)],
      ),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              obscureText: obscure,
              keyboardType: keyboardType,
              textCapitalization: textCapitalization,
              style: const TextStyle(fontSize: 15, color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(color: AppColors.textHint),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          if (suffix != null)
            GestureDetector(
              onTap: onSuffixTap,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Text(suffix!, style: const TextStyle(fontSize: 18)),
              ),
            ),
        ],
      ),
    );
  }
}
