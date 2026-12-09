import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import 'pressable.dart';

import 'package:flutter_svg/flutter_svg.dart';

import 'home_icons.dart';

/// A round shortcut with its name underneath, as in a wallet card.
class AppQuickAction extends StatelessWidget {
  /// A flat icon in a soft circle; ignored when there is an [illustration].
  final IconData? icon;

  /// A 3D picture, shown as it is.
  final HomeIcon? illustration;
  final String label;
  final VoidCallback onTap;

  /// A count on the icon; nothing is shown for zero.
  final int badge;

  const AppQuickAction({
    super.key,
    this.icon,
    this.illustration,
    required this.label,
    required this.onTap,
    this.badge = 0,
  }) : assert(
         icon != null || illustration != null,
         'Give an icon or a picture',
       );

  @override
  Widget build(BuildContext context) {
    return Pressable(
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 64, minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Badge.count(
                    count: badge,
                    isLabelVisible: badge > 0,
                    backgroundColor: AppColors.tertiary700,
                    child: illustration != null
                        ? DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(19),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.secondary900.withValues(
                                    alpha: .18,
                                  ),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: SvgPicture.asset(
                              illustration!.asset,
                              width: 52,
                              height: 52,
                              excludeFromSemantics: true,
                            ),
                          )
                        : Container(
                            width: 48,
                            height: 48,
                            decoration: const BoxDecoration(
                              color: AppColors.primary200,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              icon,
                              size: 22,
                              color: AppColors.secondary700,
                            ),
                          ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.secondary900,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
