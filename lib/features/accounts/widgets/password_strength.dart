import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../utils/validators.dart';

/// Four bars and a word describing how strong a new password is.
class PasswordStrengthMeter extends StatelessWidget {
  final String password;

  const PasswordStrengthMeter({super.key, required this.password});

  static const List<String> _labels = [
    'Belum diisi',
    'Lemah',
    'Cukup',
    'Bagus',
    'Kuat',
  ];
  static const List<Color> _barColors = [
    AppColors.neutral400,
    AppColors.tertiary600,
    AppColors.orange,
    AppColors.primary300,
    AppColors.secondary500,
  ];
  static const List<Color> _textColors = [
    AppColors.neutral800,
    AppColors.tertiary800,
    AppColors.secondary700,
    AppColors.primary700,
    AppColors.secondary600,
  ];

  @override
  Widget build(BuildContext context) {
    final score = AuthValidators.passwordScore(password);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 8,
            child: Row(
              children: [
                for (var i = 0; i < 4; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      height: i < score ? 8 : 6,
                      decoration: BoxDecoration(
                        color: i < score
                            ? _barColors[score]
                            : AppColors.neutral400,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 6),
          Semantics(
            liveRegion: true,
            child: Text.rich(
              TextSpan(
                text: 'Kekuatan: ',
                children: [
                  TextSpan(
                    text: _labels[score],
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _textColors[score],
                    ),
                  ),
                ],
              ),
              style: const TextStyle(fontSize: 12, color: AppColors.neutral800),
            ),
          ),
        ],
      ),
    );
  }
}

/// Live checklist of what a new password needs.
class PasswordChecklist extends StatelessWidget {
  final String password;
  final String confirmation;

  const PasswordChecklist({
    super.key,
    required this.password,
    required this.confirmation,
  });

  @override
  Widget build(BuildContext context) {
    final rules = <(String, bool)>[
      (
        'Minimal 8 karakter',
        password.length >= AuthValidators.minPasswordLength,
      ),
      (
        'Tidak cuma angka',
        password.isNotEmpty && !AuthValidators.isDigitsOnly(password),
      ),
      (
        'Gabungan huruf dan angka atau simbol (disarankan)',
        RegExp('[A-Za-z]').hasMatch(password) &&
            RegExp('[^A-Za-z]').hasMatch(password),
      ),
      (
        'Kedua kata sandi sama',
        password.isNotEmpty && password == confirmation,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.neutral300,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.neutral400),
      ),
      child: Column(
        children: [
          for (final (label, met) in rules)
            _Rule(key: ValueKey(label), label: label, met: met),
        ],
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  final String label;
  final bool met;

  const _Rule({super.key, required this.label, required this.met});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: met,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            AnimatedScale(
              scale: met ? 1.1 : 1,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutBack,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: met ? AppColors.primary500 : Colors.transparent,
                  border: Border.all(
                    color: met ? AppColors.primary500 : AppColors.neutral500,
                  ),
                ),
                child: met
                    ? const Icon(
                        LucideIcons.check,
                        size: 12,
                        color: AppColors.neutral50,
                      )
                    : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: met ? AppColors.secondary800 : AppColors.neutral800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
