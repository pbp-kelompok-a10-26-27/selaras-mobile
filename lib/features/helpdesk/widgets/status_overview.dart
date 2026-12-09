import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/count_up.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/pressable.dart';
import '../models/ticket.dart';
import 'ticket_badges.dart';

/// Ticket counts by status; each one is also the filter for that status.
class StatusOverview extends StatelessWidget {
  /// `null` while loading.
  final TicketStats? stats;
  final TicketStatus? selected;
  final ValueChanged<TicketStatus?> onSelected;

  const StatusOverview({
    super.key,
    required this.stats,
    required this.selected,
    required this.onSelected,
  });

  static const TextStyle _number = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.secondary900,
  );

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = MediaQuery.textScalerOf(context).scale(1);
          final columns = constraints.maxWidth / scale < 250 ? 2 : 4;
          return Wrap(
            children: [
              for (final status in TicketStatus.values)
                SizedBox(
                  width: constraints.maxWidth / columns,
                  child: _tile(context, status),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _tile(BuildContext context, TicketStatus status) {
    final active = status == selected;
    final count = stats?.status(status);

    return Pressable(
      child: MergeSemantics(
        child: Semantics(
          button: true,
          selected: active,
          child: InkWell(
            key: Key('status-${status.api}'),
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              HapticFeedback.selectionClick();
              onSelected(active ? null : status);
            },
            child: AnimatedContainer(
              duration: reduceMotion(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              margin: const EdgeInsets.all(2),
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
              decoration: BoxDecoration(
                color: active ? status.tint : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: active ? AppColors.secondary600 : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: status.tint,
                    child: Icon(
                      status.icon,
                      size: 18,
                      color: AppColors.secondary900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (count == null)
                    const Text('–', style: _number)
                  else
                    CountUp(count, style: _number),
                  Text(
                    status.label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.neutral900,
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
