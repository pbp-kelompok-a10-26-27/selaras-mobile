import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/motion.dart';
import '../models/ticket.dart';
import '../../../core/utils/relative_time.dart';
import '../../../core/widgets/user_avatar.dart';

/// One message of the conversation. Swipe it to the right, hold it or use the
/// arrow button to quote it.
class MessageBubble extends StatefulWidget {
  final TicketMessage message;

  /// `null` when the user cannot reply to this ticket.
  final VoidCallback? onReply;
  final VoidCallback? onQuoteTap;

  /// Briefly lit up after jumping to it from a quote.
  final bool highlighted;

  const MessageBubble({
    super.key,
    required this.message,
    this.onReply,
    this.onQuoteTap,
    this.highlighted = false,
  });

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {
  static const double _trigger = 48;
  double _pull = 0;

  Future<void> _menu() async {
    final messenger = ScaffoldMessenger.of(context);
    final choice = await showOptionSheet<String>(
      context,
      title: 'Pesan ${widget.message.authorName}',
      options: [
        if (widget.onReply != null)
          const SheetOption(
            value: 'reply',
            label: 'Balas',
            icon: LucideIcons.reply,
          ),
        const SheetOption(
          value: 'copy',
          label: 'Salin teks',
          icon: LucideIcons.copy,
        ),
      ],
    );
    if (choice == 'reply') widget.onReply!();
    if (choice == 'copy') {
      await Clipboard.setData(ClipboardData(text: widget.message.text));
      showToast(
        messenger,
        title: 'Pesan kesalin',
        message: 'Tinggal tempel di mana aja.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    final own = message.isOwn;
    final canReply = widget.onReply != null;
    final text = own ? AppColors.neutral50 : AppColors.secondary900;
    final muted = own ? AppColors.primary200 : AppColors.neutral900;

    final bubble = AnimatedContainer(
      duration: reduceMotion(context)
          ? Duration.zero
          : const Duration(milliseconds: 300),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: BoxDecoration(
        color: own ? AppColors.secondary700 : AppColors.neutral50,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(own ? 18 : 4),
          bottomRight: Radius.circular(own ? 4 : 18),
        ),
        border: Border.all(
          color: widget.highlighted
              ? AppColors.orange
              : own
              ? AppColors.secondary700
              : AppColors.neutral400,
          width: widget.highlighted ? 2.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Wraps instead of overflowing on a narrow screen or big text
          Wrap(
            spacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                message.authorName,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: own ? AppColors.neutral50 : AppColors.secondary900,
                ),
              ),
              if (message.authorUsername.isNotEmpty)
                Text(
                  '@${message.authorUsername}',
                  style: TextStyle(fontSize: 12, color: muted),
                ),
              if (message.isAdmin)
                Text(
                  '· Tim SELARAS',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: own ? AppColors.primary200 : AppColors.secondary600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 2),
          if (message.replyTo != null) _quote(message.replyTo!, muted),
          Text(message.text, style: TextStyle(height: 1.45, color: text)),
          const SizedBox(height: 2),
          Text(
            '${relativeTime(message.createdAt)} · '
            '${clockTime(message.createdAt)}',
            style: TextStyle(fontSize: 11, color: muted),
          ),
        ],
      ),
    );

    final avatar = Padding(
      padding: const EdgeInsets.only(top: 2),
      child: UserAvatar(
        name: message.authorName,
        imageUrl: message.authorAvatarUrl,
        size: 32,
      ),
    );

    final replyButton = IconButton(
      tooltip: 'Balas pesan ini',
      iconSize: 18,
      color: AppColors.secondary600,
      onPressed: widget.onReply,
      icon: const Icon(LucideIcons.reply),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        customSemanticsActions: {
          if (canReply)
            const CustomSemanticsAction(label: 'Balas'): widget.onReply!,
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onLongPress: _menu,
          onHorizontalDragUpdate: canReply
              ? (details) => setState(
                  () => _pull = (_pull + details.delta.dx).clamp(0, 72),
                )
              : null,
          onHorizontalDragEnd: canReply
              ? (_) {
                  if (_pull >= _trigger) {
                    HapticFeedback.mediumImpact();
                    widget.onReply!();
                  }
                  setState(() => _pull = 0);
                }
              : null,
          child: Transform.translate(
            offset: Offset(_pull, 0),
            child: Row(
              mainAxisAlignment: own
                  ? MainAxisAlignment.end
                  : MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!own) ...[avatar, const SizedBox(width: 8)],
                if (own && canReply) replyButton,
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: bubble,
                  ),
                ),
                if (!own && canReply) replyButton,
                if (own) ...[const SizedBox(width: 8), avatar],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _quote(QuotedMessage quote, Color color) => Padding(
    padding: const EdgeInsets.only(top: 4, bottom: 6),
    child: InkWell(
      onTap: widget.onQuoteTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.only(left: 8, top: 2, bottom: 2),
        decoration: const BoxDecoration(
          border: Border(
            left: BorderSide(color: AppColors.primary300, width: 3),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              quote.authorName,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            Text(
              quote.excerpt,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: color),
            ),
          ],
        ),
      ),
    ),
  );
}
