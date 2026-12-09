import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import 'falling_leaves.dart';
import 'floating_art.dart';
import '../../../core/widgets/motion.dart';

/// Shared layout of the sign-in pages, mirroring the website: a rounded card
/// over falling leaves, with an illustrated panel and the form. The panel sits
/// above the form on phones and beside it on wide screens.
class AuthScaffold extends StatelessWidget {
  final IconData icon;
  final String eyebrow;
  final String tagline;

  /// Extra content under the tagline, e.g. the recovery steps.
  final Widget? steps;

  /// On wide screens, put the illustration on the right (the register page).
  final bool panelOnRight;

  final Widget child;

  const AuthScaffold({
    super.key,
    required this.icon,
    required this.eyebrow,
    required this.tagline,
    required this.child,
    this.steps,
    this.panelOnRight = false,
  });

  static const double _wideBreakpoint = 860;

  @override
  Widget build(BuildContext context) {
    // Read above the Scaffold, which consumes the inset for its body
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      backgroundColor: AppColors.primary50,
      body: Stack(
        children: [
          const Positioned.fill(child: FallingLeaves()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= _wideBreakpoint;
                final panel = _Panel(
                  icon: icon,
                  eyebrow: eyebrow,
                  tagline: tagline,
                  steps: steps,
                  wide: wide,
                  // Make room for the form while typing on a phone
                  compact: !wide && keyboardOpen,
                );
                // The wide form column is centred with padding rather than a
                // max width: IntrinsicHeight measures text at the width it is
                // given, so that width has to be the real one.
                final cardWidth = math.min(constraints.maxWidth - 32, 1000.0);
                final side = math.max(48.0, (cardWidth * 7 / 12 - 440) / 2);
                final form = Padding(
                  padding: wide
                      ? EdgeInsets.symmetric(horizontal: side, vertical: 48)
                      : const EdgeInsets.fromLTRB(22, 26, 22, 26),
                  // Short forms sit in the middle of the tall wide card. The card
                  // is as tall as the form was measured, and on the web text is
                  // measured a few pixels off, so the form may be taller than
                  // that: let it be, the card has padding to spare.
                  child: OverflowBox(
                    fit: OverflowBoxFit.deferToChild,
                    minHeight: 0,
                    maxHeight: double.infinity,
                    alignment: Alignment.center,
                    child: Reveal(
                      delay: const Duration(milliseconds: 120),
                      child: child,
                    ),
                  ),
                );

                return Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: wide ? 1000 : 520),
                      child: Reveal(
                        offset: 0,
                        child: _Card(
                          child: wide
                              ? IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    textDirection: panelOnRight
                                        ? TextDirection.rtl
                                        : TextDirection.ltr,
                                    children: [
                                      Expanded(flex: 5, child: panel),
                                      Expanded(
                                        flex: 7,
                                        child: Directionality(
                                          textDirection: TextDirection.ltr,
                                          child: form,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [panel, form],
                                ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;

  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.neutral50,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.secondary900.withValues(alpha: 0.07),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.neutral400),
      ),
      child: child,
    );
  }
}

class _Panel extends StatelessWidget {
  final IconData icon;
  final String eyebrow;
  final String tagline;
  final Widget? steps;
  final bool wide;
  final bool compact;

  const _Panel({
    required this.icon,
    required this.eyebrow,
    required this.tagline,
    required this.steps,
    required this.wide,
    required this.compact,
  });

  /// A soft round glow in a corner of the panel.
  Widget _glow(double size, Color color) => IgnorePointer(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();

    final brand = Row(
      textDirection: TextDirection.ltr,
      children: [
        if (canPop) ...[
          IconButton(
            tooltip: 'Kembali',
            onPressed: () => Navigator.of(context).maybePop(),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.neutral50.withValues(alpha: 0.75),
              foregroundColor: AppColors.secondary700,
            ),
            icon: const Icon(LucideIcons.arrowLeft, size: 20),
          ),
          const SizedBox(width: 8),
        ],
        Image.asset(
          'assets/images/logo.png',
          height: 44,
          excludeFromSemantics: true,
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            'SELARAS',
            overflow: TextOverflow.ellipsis,
            style: AppFonts.heading.copyWith(
              fontSize: 22,
              letterSpacing: 1,
              color: AppColors.primary900,
            ),
          ),
        ),
      ],
    );

    final illustration = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(height: wide ? 24 : 6),
        FloatingArt(icon: icon, size: wide ? 200 : 128),
        const SizedBox(height: 14),
        Text(
          eyebrow.toUpperCase(),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 2,
            color: AppColors.secondary300,
          ),
        ),
        const SizedBox(height: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300),
          child: Text(
            tagline,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: AppColors.secondary600,
            ),
          ),
        ),
        if (steps != null) ...[SizedBox(height: wide ? 32 : 18), steps!],
      ],
    );

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary100,
            AppColors.primary200,
            AppColors.primary50,
          ],
        ),
        border: Border(bottom: BorderSide(color: AppColors.neutral400)),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -60,
            left: -60,
            child: _glow(200, AppColors.tertiary200),
          ),
          Positioned(
            bottom: -90,
            right: -80,
            child: _glow(260, AppColors.primary300.withValues(alpha: 0.45)),
          ),
          Padding(
            padding: wide ? const EdgeInsets.all(40) : const EdgeInsets.all(18),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: wide
                    ? MainAxisAlignment.spaceBetween
                    : MainAxisAlignment.start,
                children: [
                  brand,
                  SmoothSize(
                    child: compact
                        ? const SizedBox(width: double.infinity)
                        : illustration,
                  ),
                  if (wide)
                    const Text(
                      '© SELARAS. Hidup selaras dengan bumi.',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.neutral800,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The page title and subtitle above a form.
class AuthHeading extends StatelessWidget {
  final String title;
  final String subtitle;

  final TextAlign textAlign;

  const AuthHeading({
    super.key,
    required this.title,
    required this.subtitle,
    this.textAlign = TextAlign.start,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: textAlign,
              style: AppFonts.heading.copyWith(
                fontSize: 28,
                color: AppColors.secondary900,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: textAlign,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: AppColors.neutral800,
            ),
          ),
        ],
      ),
    );
  }
}
