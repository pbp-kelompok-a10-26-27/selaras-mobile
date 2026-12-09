import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../models/ticket.dart';
import '../../../core/utils/relative_time.dart';
import 'ticket_badges.dart';

/// One ticket in the list.
class TicketCard extends StatelessWidget {
  final Ticket ticket;
  final VoidCallback onTap;

  /// Shown beside the list on wide screens.
  final bool selected;

  /// Admins see everyone's tickets, so they need to know whose.
  final bool showRequester;

  const TicketCard({
    super.key,
    required this.ticket,
    required this.onTap,
    this.selected = false,
    this.showRequester = false,
  });

  static const TextStyle _meta = TextStyle(
    fontSize: 12,
    color: AppColors.neutral900,
  );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: selected
              ? Border.all(color: AppColors.secondary600, width: 2)
              : null,
        ),
        child: AppCard(
          onTap: onTap,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  TicketPill.status(ticket.status),
                  TicketPill.priority(ticket.priority),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                ticket.subject,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.secondary900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                ticket.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  height: 1.4,
                  color: AppColors.neutral900,
                ),
              ),
              const Divider(height: 20, color: AppColors.neutral400),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('#${ticket.shortId}', style: _meta),
                  Text(relativeTime(ticket.createdAt), style: _meta),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        LucideIcons.messageCircle,
                        size: 14,
                        color: AppColors.neutral900,
                        semanticLabel: 'Balasan',
                      ),
                      const SizedBox(width: 4),
                      Text('${ticket.messagesCount}', style: _meta),
                    ],
                  ),
                  if (showRequester)
                    Text('Dari ${ticket.requester}', style: _meta),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
