import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/relative_time.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/feedback.dart';
import '../../accounts/data/auth_api.dart';
import '../../accounts/state/auth_scope.dart';
import '../../helpdesk/data/helpdesk_api.dart';
import '../../helpdesk/models/ticket.dart';
import '../../helpdesk/screens/image_viewer_screen.dart';
import '../../helpdesk/widgets/attachment_thumb.dart';
import '../../helpdesk/widgets/message_bubble.dart';
import '../../helpdesk/widgets/reply_composer.dart';
import '../../helpdesk/widgets/ticket_badges.dart';
import '../data/admin_api.dart';
import '../models/admin_models.dart';
import '../widgets/admin_widgets.dart';

typedef _Thread = (AdminTicket, List<TicketMessage>);

/// One ticket from the admin side: take it, answer it, move it along.
class AdminTicketScreen extends StatefulWidget {
  final String ticketId;

  const AdminTicketScreen({super.key, required this.ticketId});

  @override
  State<AdminTicketScreen> createState() => _AdminTicketScreenState();
}

class _AdminTicketScreenState extends State<AdminTicketScreen> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  final Map<int, Future<Uint8List>> _images = {};
  TicketMessage? _quoted;
  String? _sendError;
  bool _sending = false;
  bool _busy = false;
  Future<void> Function()? _reload;

  String get _path => 'helpdesk/tickets/${widget.ticketId}/';

  AdminApi get _api => AdminApi(AuthScope.of(context));

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<_Thread> _load() async {
    final api = _api;
    final ticket = await api.get(_path, AdminTicket.fromJson);
    final messages = await api.call('GET', '${_path}messages/');
    return (
      ticket,
      AdminApi.parse(
        {'items': messages},
        (json) => [
          for (final item in json['items'] as List<dynamic>)
            TicketMessage.fromJson(item as Json),
        ],
      ),
    );
  }

  Future<Uint8List>? _bytes(Attachment attachment) {
    if (attachment.isLink) return null;
    final auth = AuthScope.of(context);
    return _images.putIfAbsent(
      attachment.id,
      () => auth.authorized(
        (token) => HelpdeskApi(auth.api).image(token, attachment.url),
      )..ignore(),
    );
  }

  /// Runs one change, then shows what the server says now. The page itself is
  /// the confirmation: a toast would cover the reply box.
  Future<void> _change(Future<Object?> Function() run) async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await run();
      HapticFeedback.mediumImpact();
    } on AuthException catch (error) {
      if (!error.isUnauthorized) {
        showToast(
          messenger,
          type: ToastType.warning,
          title: 'Belum berhasil',
          message: error.message,
        );
      }
    }
    // Also after a refusal: someone else may have changed it
    if (mounted) await _reload?.call();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _assign() => _change(() => _api.call('POST', '${_path}assign/'));

  Future<void> _status(AdminTicket ticket) async {
    final choice = await showOptionSheet<TicketStatus>(
      context,
      title: 'Ubah status',
      options: [
        // "Terbuka" is only a ticket's starting state
        for (final status in TicketStatus.values.skip(1))
          if (status != ticket.status)
            SheetOption(value: status, label: status.label, icon: status.icon),
      ],
    );
    if (choice == null || !mounted) return;
    await _change(
      () => _api.call('PATCH', _path, body: {'status': choice.api}),
    );
  }

  Future<void> _delete() async {
    final api = _api;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final sure = await showConfirmSheet(
      context,
      title: 'Hapus tiket ini?',
      message: 'Percakapan dan gambarnya ikut kehapus buat selamanya.',
      confirmLabel: 'Ya, hapus',
      danger: true,
    );
    if (!sure) return;
    try {
      await api.call('DELETE', _path);
      showToast(
        messenger,
        title: 'Tiket dihapus',
        message: 'Udah nggak ada di daftar.',
      );
      navigator.pop();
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

  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() {
      _sending = true;
      _sendError = null;
    });
    try {
      await _api.call(
        'POST',
        '${_path}messages/',
        body: {'message': text, 'reply_to': _quoted?.id},
      );
      HapticFeedback.lightImpact();
      if (!mounted) return;
      _text.clear();
      _quoted = null;
      await _reload?.call();
    } on AuthException catch (error) {
      if (mounted && !error.isUnauthorized) _sendError = error.message;
    }
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('#${widget.ticketId.split('-').first.toUpperCase()}'),
        backgroundColor: AppColors.secondary700,
        actions: [
          IconButton(
            tooltip: 'Hapus tiket',
            onPressed: _delete,
            icon: const Icon(LucideIcons.trash2),
          ),
        ],
      ),
      body: AdminLoader<_Thread>(
        load: _load,
        builder: (context, data, reload) {
          _reload = reload;
          final (ticket, messages) = data;
          return Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.secondary600,
                  onRefresh: reload,
                  child: AdminPage(
                    children: [
                      _summary(ticket),
                      if (ticket.attachments.isNotEmpty) _pictures(ticket),
                      const AppSectionTitle('Percakapan'),
                      if (messages.isEmpty)
                        const Text('Belum ada balasan.', style: adminMeta),
                      for (final message in messages)
                        MessageBubble(
                          key: ValueKey(message.id),
                          message: message,
                          onReply: ticket.canReply
                              ? () {
                                  setState(() => _quoted = message);
                                  _focus.requestFocus();
                                }
                              : null,
                        ),
                    ],
                  ),
                ),
              ),
              if (ticket.canReply)
                ReplyComposer(
                  controller: _text,
                  focusNode: _focus,
                  quoted: _quoted,
                  onCancelQuote: () => setState(() => _quoted = null),
                  onSend: _send,
                  sending: _sending,
                  error: _sendError,
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _summary(AdminTicket ticket) => AppCard(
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
        Text(ticket.subject, style: adminTitle.copyWith(fontSize: 18)),
        Text(
          'Dari ${ticket.requester} · ${relativeTime(ticket.createdAt)}',
          style: adminMeta,
        ),
        if (ticket.requesterEmail.isNotEmpty)
          SelectableText(ticket.requesterEmail, style: adminMeta),
        const SizedBox(height: 10),
        Text(
          ticket.description,
          style: const TextStyle(height: 1.5, color: AppColors.secondary900),
        ),
        const Divider(height: 24, color: AppColors.neutral400),
        Text(
          ticket.assignee == null
              ? 'Belum ada koordinator'
              : 'Koordinator: ${ticket.assignee}',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.secondary900,
          ),
        ),
        if (ticket.canAssign) ...[
          const SizedBox(height: 10),
          AppButton(
            label: 'Ambil tiket ini',
            iconLeft: LucideIcons.userCheck,
            loading: _busy,
            onPressed: _assign,
          ),
        ],
        if (ticket.canUpdateStatus) ...[
          const SizedBox(height: 10),
          AppButton(
            label: 'Ubah status',
            iconLeft: LucideIcons.refreshCw,
            variant: AppButtonVariant.outline,
            loading: _busy,
            onPressed: () => _status(ticket),
          ),
        ],
      ],
    ),
  );

  Widget _pictures(AdminTicket ticket) => Column(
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
                    child: SizedBox(
                      width: 116,
                      height: 88,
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
