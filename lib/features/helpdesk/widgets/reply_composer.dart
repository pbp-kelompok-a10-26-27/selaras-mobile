import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/motion.dart';
import '../models/ticket.dart';

/// The server's limit for one reply.
const int maxReplyLength = 5000;

/// The reply box pinned under the conversation.
class ReplyComposer extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final TicketMessage? quoted;
  final VoidCallback onCancelQuote;
  final VoidCallback onSend;
  final bool sending;
  final String? error;

  const ReplyComposer({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.quoted,
    required this.onCancelQuote,
    required this.onSend,
    required this.sending,
    this.error,
  });

  @override
  Widget build(BuildContext context) {
    final quoted = this.quoted;

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.neutral50,
        border: Border(top: BorderSide(color: AppColors.neutral400)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (error != null) FormBanner(message: error),
              SmoothSize(
                child: quoted == null
                    ? const SizedBox(width: double.infinity)
                    : _quote(quoted),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('reply-input'),
                      controller: controller,
                      focusNode: focusNode,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: maxReplyLength,
                      textCapitalization: TextCapitalization.sentences,
                      // The count only matters near the limit
                      buildCounter:
                          (
                            context, {
                            required currentLength,
                            required isFocused,
                            maxLength,
                          }) => currentLength > maxReplyLength - 500
                          ? Text('$currentLength / $maxLength')
                          : null,
                      decoration: InputDecoration(
                        hintText: 'Tulis balasan…',
                        filled: true,
                        fillColor: AppColors.neutralSurface,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  ValueListenableBuilder(
                    valueListenable: controller,
                    builder: (context, value, _) => IconButton.filled(
                      tooltip: 'Kirim balasan',
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.secondary700,
                        foregroundColor: AppColors.neutral50,
                      ),
                      onPressed: sending || value.text.trim().isEmpty
                          ? null
                          : onSend,
                      icon: sending
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send_rounded),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quote(TicketMessage message) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.only(left: 10),
    decoration: const BoxDecoration(
      border: Border(left: BorderSide(color: AppColors.primary300, width: 3)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Balas ${message.authorName}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.secondary600,
                ),
              ),
              Text(
                message.text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.neutral900,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Batal balas',
          iconSize: 18,
          onPressed: onCancelQuote,
          icon: const Icon(LucideIcons.x),
        ),
      ],
    ),
  );
}
