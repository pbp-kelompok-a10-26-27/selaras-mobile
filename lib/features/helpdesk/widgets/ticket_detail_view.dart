import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/motion.dart';
import '../../accounts/data/auth_api.dart';
import '../../accounts/state/auth_scope.dart';
import '../models/ticket.dart';
import '../screens/image_viewer_screen.dart';
import '../state/reply_drafts.dart';
import '../state/ticket_detail_controller.dart';
import '../../../core/utils/relative_time.dart';
import 'attachment_thumb.dart';
import 'message_bubble.dart';
import 'reply_composer.dart';
import 'ticket_badges.dart';

/// One ticket: its details, pictures, conversation and reply box. Used as a
/// page, and beside the list on wide screens.
class TicketDetailView extends StatefulWidget {
  final String ticketId;

  /// Shown in a pane, so without a back button.
  final bool embedded;
  final VoidCallback onDeleted;

  /// Something about the ticket changed, e.g. a reply was sent.
  final VoidCallback? onChanged;

  const TicketDetailView({
    super.key,
    required this.ticketId,
    required this.onDeleted,
    this.onChanged,
    this.embedded = false,
  });

  @override
  State<TicketDetailView> createState() => _TicketDetailViewState();
}

class _TicketDetailViewState extends State<TicketDetailView> {
  TicketDetailController? _controller;
  final _text = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  final Map<int, Future<Uint8List>> _images = {};
  final Map<int, GlobalKey> _messageKeys = {};
  String _userId = '';
  TicketMessage? _quoted;
  String? _sendError;
  int? _highlighted;
  bool _expanded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    final auth = AuthScope.of(context);
    _userId = auth.user?.id ?? '';
    final controller = _controller = TicketDetailController(
      auth,
      widget.ticketId,
    );
    _text.text = ReplyDrafts.read(_userId, widget.ticketId);
    _text.addListener(
      () => ReplyDrafts.save(_userId, widget.ticketId, _text.text),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.load());
  }

  @override
  void dispose() {
    _controller?.dispose();
    _text.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String get _shortId => widget.ticketId.length > 8
      ? widget.ticketId.substring(0, 8).toUpperCase()
      : widget.ticketId.toUpperCase();

  /// Uploads are fetched once and kept while the ticket is open.
  Future<Uint8List>? _bytes(Attachment attachment) {
    if (attachment.isLink) return null;
    return _images.putIfAbsent(
      attachment.id,
      // A failure is shown by the picture itself
      () => _controller!.image(attachment)..ignore(),
    );
  }

  void _reply(TicketMessage message) {
    setState(() => _quoted = message);
    _focus.requestFocus();
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _sendError = null);
    try {
      await _controller!.send(text, replyTo: _quoted?.id);
      HapticFeedback.lightImpact();
      ReplyDrafts.save(_userId, widget.ticketId, '');
      if (!mounted) return;
      _text.clear();
      setState(() => _quoted = null);
      widget.onChanged?.call();
      WidgetsBinding.instance.addPostFrameCallback((_) => _toBottom());
    } on AuthException catch (error) {
      if (!mounted || error.isUnauthorized) return;
      if (_controller!.ticket?.canReply == false) {
        showToast(
          messenger,
          type: ToastType.warning,
          title: 'Balasan nggak terkirim',
          message: error.message,
        );
      } else {
        setState(() => _sendError = error.message);
      }
    }
  }

  void _toBottom() {
    if (!_scroll.hasClients) return;
    final end = _scroll.position.maxScrollExtent;
    if (reduceMotion(context)) {
      _scroll.jumpTo(end);
    } else {
      _scroll.animateTo(
        end,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  /// Scrolls to the quoted message and lights it up for a moment.
  Future<void> _showMessage(int id) async {
    final target = _messageKeys[id]?.currentContext;
    if (target == null) return;
    setState(() => _highlighted = id);
    await Scrollable.ensureVisible(
      target,
      alignment: 0.3,
      duration: reduceMotion(context)
          ? Duration.zero
          : const Duration(milliseconds: 300),
    );
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (mounted && _highlighted == id) setState(() => _highlighted = null);
  }

  Future<void> _menu() async {
    final messenger = ScaffoldMessenger.of(context);
    final choice = await showOptionSheet<String>(
      context,
      title: 'Tiket #$_shortId',
      options: const [
        SheetOption(
          value: 'copy',
          label: 'Salin ID tiket',
          icon: LucideIcons.copy,
        ),
        SheetOption(
          value: 'reload',
          label: 'Muat ulang',
          icon: LucideIcons.refreshCw,
        ),
        SheetOption(
          value: 'delete',
          label: 'Hapus tiket',
          icon: LucideIcons.trash2,
          danger: true,
        ),
      ],
    );
    if (!mounted) return;
    switch (choice) {
      case 'copy':
        await Clipboard.setData(ClipboardData(text: widget.ticketId));
        showToast(
          messenger,
          title: 'ID tiket kesalin',
          message: 'Tinggal tempel di mana aja.',
        );
      case 'reload':
        await _controller!.load();
      case 'delete':
        await _delete(messenger);
    }
  }

  Future<void> _delete(ScaffoldMessengerState messenger) async {
    final sure = await showConfirmSheet(
      context,
      title: 'Hapus tiket ini?',
      message:
          'Percakapan dan gambarnya ikut kehapus, dan nggak bisa dibalikin.',
      confirmLabel: 'Ya, hapus',
      danger: true,
    );
    if (!sure) return;
    try {
      await _controller!.delete();
      ReplyDrafts.save(_userId, widget.ticketId, '');
      showToast(
        messenger,
        title: 'Tiket dihapus',
        message: 'Udah nggak ada di daftarmu.',
      );
      if (mounted) widget.onDeleted();
    } on AuthException catch (error) {
      if (error.isUnauthorized) return;
      showToast(
        messenger,
        type: ToastType.warning,
        title: 'Belum kehapus',
        message: error.message,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller!;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final ticket = controller.ticket;
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: !widget.embedded,
            // Beside the list it is a slim pane header, not a second app bar
            toolbarHeight: widget.embedded ? 48 : null,
            backgroundColor: widget.embedded
                ? AppColors.neutral50
                : AppColors.secondary700,
            foregroundColor: widget.embedded ? AppColors.secondary900 : null,
            title: Text(
              '#$_shortId',
              style: widget.embedded
                  ? const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.secondary900,
                    )
                  : null,
            ),
            actions: [
              if (ticket != null)
                IconButton(
                  tooltip: 'Menu tiket',
                  onPressed: _menu,
                  icon: const Icon(LucideIcons.ellipsisVertical),
                ),
            ],
          ),
          body: Column(
            children: [
              Expanded(child: _body(controller)),
              if (ticket != null && ticket.canReply)
                ReplyComposer(
                  controller: _text,
                  focusNode: _focus,
                  quoted: _quoted,
                  onCancelQuote: () => setState(() => _quoted = null),
                  onSend: _send,
                  sending: controller.sending,
                  error: _sendError,
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _body(TicketDetailController controller) {
    final ticket = controller.ticket;
    if (ticket == null) {
      if (controller.error != null) {
        return Center(
          child: SingleChildScrollView(
            child: AppMessageState(
              icon: LucideIcons.wifiOff,
              title: 'Tiketnya belum kebuka',
              message: controller.error!,
              actionLabel: 'Coba lagi',
              onAction: controller.load,
            ),
          ),
        );
      }
      return const SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            AppSkeleton(height: 220),
            SizedBox(height: 12),
            AppSkeleton(height: 70),
            SizedBox(height: 12),
            AppSkeleton(height: 70),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.secondary600,
      onRefresh: controller.load,
      child: SingleChildScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Reveal(offset: 16, child: _summary(ticket)),
                if (ticket.attachments.isNotEmpty) _pictures(ticket),
                const AppSectionTitle('Percakapan'),
                if (controller.messages.isEmpty)
                  const AppMessageState(
                    icon: LucideIcons.messagesSquare,
                    title: 'Belum ada balasan',
                    message: 'Tim kami bakal bales secepatnya, ya.',
                  ),
                for (final message in controller.messages)
                  MessageBubble(
                    key: _messageKeys[message.id] ??= GlobalKey(),
                    message: message,
                    highlighted: _highlighted == message.id,
                    onReply: ticket.canReply ? () => _reply(message) : null,
                    onQuoteTap: message.replyTo == null
                        ? null
                        : () => _showMessage(message.replyTo!.id),
                  ),
                if (!ticket.canReply) _readOnly(ticket),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _summary(TicketDetail ticket) {
    final long = ticket.description.length > 240;

    return AppCard(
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
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.secondary900,
            ),
          ),
          Text(
            'Dibuat ${relativeTime(ticket.createdAt)} oleh ${ticket.requester}',
            style: const TextStyle(fontSize: 12, color: AppColors.neutral900),
          ),
          const SizedBox(height: 14),
          _timeline(ticket.status),
          const Divider(height: 24, color: AppColors.neutral400),
          SmoothSize(
            child: Text(
              ticket.description,
              maxLines: long && !_expanded ? 5 : null,
              overflow: long && !_expanded ? TextOverflow.ellipsis : null,
              style: const TextStyle(
                height: 1.5,
                color: AppColors.secondary900,
              ),
            ),
          ),
          if (long)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(() => _expanded = !_expanded),
                child: Text(
                  _expanded ? 'Tutup' : 'Lihat selengkapnya',
                  style: const TextStyle(color: AppColors.secondary600),
                ),
              ),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                LucideIcons.headset,
                size: 18,
                color: AppColors.secondary600,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  ticket.assignee == null
                      ? 'Belum ada koordinator'
                      : 'Koordinator: ${ticket.assignee}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.secondary900,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Where the ticket is on its way from opened to finished.
  Widget _timeline(TicketStatus status) {
    final end = status == TicketStatus.closed
        ? TicketStatus.closed
        : TicketStatus.resolved;
    final steps = [TicketStatus.open, TicketStatus.inProgress, end];
    final reached = steps.indexOf(status);

    return Semantics(
      label: 'Status: ${status.label}',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, step) in steps.indexed)
            Expanded(
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _line(index == 0 ? null : index <= reached),
                      ),
                      CircleAvatar(
                        radius: 15,
                        backgroundColor: index <= reached
                            ? AppColors.secondary700
                            : AppColors.neutral400,
                        child: Icon(
                          step.icon,
                          size: 15,
                          color: index <= reached
                              ? AppColors.neutral50
                              : AppColors.neutral900,
                        ),
                      ),
                      Expanded(
                        child: _line(
                          index == steps.length - 1 ? null : index < reached,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    // The pill above already names the current status
                    step.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: index == reached
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: AppColors.neutral900,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _line(bool? done) => Container(
    height: 3,
    color: done == null
        ? Colors.transparent
        : done
        ? AppColors.secondary700
        : AppColors.neutral400,
  );

  Widget _pictures(TicketDetail ticket) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionTitle('Tangkapan layar (${ticket.attachments.length})'),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: 10,
            children: [
              for (final (index, item) in ticket.attachments.indexed)
                Semantics(
                  button: true,
                  label: 'Lihat gambar ${index + 1} ukuran penuh',
                  child: InkWell(
                    key: Key('attachment-${item.id}'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => ImageViewerScreen(
                          attachments: ticket.attachments,
                          bytes: _bytes,
                          initial: index,
                        ),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 116,
                        height: 88,
                        // Holds the space while the picture loads
                        color: AppColors.neutral400,
                        child: AttachmentImage(
                          attachment: item,
                          bytes: _bytes(item),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _readOnly(TicketDetail ticket) {
    final closed = ticket.status == TicketStatus.closed;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: AppCard(
        child: AppMenuRow(
          icon: closed ? LucideIcons.lock : LucideIcons.eye,
          title: closed ? 'Tiket ini udah ditutup' : 'Cuma bisa dilihat',
          subtitle: closed
              ? 'Masih butuh bantuan? Bikin tiket baru aja.'
              : 'Cuma pengirim dan koordinator yang bisa balas.',
        ),
      ),
    );
  }
}
