import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/pressable.dart';
import '../../accounts/screens/auth_form_mixin.dart';
import '../../accounts/state/auth_scope.dart';
import '../data/attachment_picker.dart';
import '../data/helpdesk_api.dart';
import '../models/ticket.dart';
import '../utils/attachment_rules.dart';
import '../widgets/ticket_badges.dart';

/// Opens a ticket. Pops with the new ticket's id.
class CreateTicketScreen extends StatefulWidget {
  const CreateTicketScreen({super.key});

  @override
  State<CreateTicketScreen> createState() => _CreateTicketScreenState();
}

class _CreateTicketScreenState extends State<CreateTicketScreen>
    with AuthFormMixin {
  /// Shortcuts that write the title for common problems.
  static const Map<String, String> _topics = {
    'Lapor bug': 'Ada bug di aplikasi',
    'Akun': 'Masalah akun',
    'Donasi': 'Masalah donasi',
    'Challenge': 'Masalah challenge',
  };

  final _subject = TextEditingController();
  final _description = TextEditingController();
  final _link = TextEditingController();
  TicketPriority _priority = TicketPriority.normal;
  final List<PickedImage> _images = [];
  final List<String> _links = [];
  String? _attachmentError;
  bool _sent = false;

  int get _count => _images.length + _links.length;

  bool get _dirty =>
      !_sent &&
      (_subject.text.trim().isNotEmpty ||
          _description.text.trim().isNotEmpty ||
          _count > 0);

  /// What [_dirty] was at the last build.
  bool _wasDirty = false;

  @override
  void initState() {
    super.initState();
    // The back gesture is only held back once there is something to lose
    for (final controller in [_subject, _description]) {
      controller.addListener(() {
        if (_dirty != _wasDirty) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _subject.dispose();
    _description.dispose();
    _link.dispose();
    super.dispose();
  }

  /// Never overwrites a title the user wrote.
  void _useTopic(String title) {
    final current = _subject.text.trim();
    if (current.isNotEmpty && !_topics.containsValue(current)) return;
    HapticFeedback.selectionClick();
    _subject.text = title;
    clearError('subject');
  }

  Future<void> _addPhotos() async {
    if (_count >= maxAttachments) return;
    final source = await showOptionSheet<AttachmentSource>(
      context,
      title: 'Tambah foto',
      options: const [
        SheetOption(
          value: AttachmentSource.camera,
          label: 'Ambil foto',
          icon: LucideIcons.camera,
        ),
        SheetOption(
          value: AttachmentSource.gallery,
          label: 'Pilih dari galeri',
          icon: LucideIcons.images,
        ),
      ],
    );
    if (source == null || !mounted) return;

    final List<PickedImage> picked;
    try {
      picked = await AttachmentPicker.instance.pick(
        source,
        maxAttachments - _count,
      );
    } on Exception {
      if (mounted) {
        setState(
          () => _attachmentError =
              'Kamera atau galeri nggak bisa dibuka. Cek izin aplikasinya, ya.',
        );
      }
      return;
    }
    if (!mounted) return;
    setState(() {
      final problems = <String>[];
      for (final image in picked) {
        final problem = imageProblem(image);
        if (problem == null) {
          _images.add(image);
        } else {
          problems.add(problem);
        }
      }
      _attachmentError = problems.isEmpty ? null : problems.join(' ');
      fieldErrors.remove('attachments');
    });
  }

  void _addLink() {
    final link = _link.text.trim();
    if (link.isEmpty) return;
    setState(() {
      _attachmentError = _count >= maxAttachments
          ? 'Maksimal $maxAttachments gambar atau tautan.'
          : linkProblem(link, _links);
      if (_attachmentError == null) {
        _links.add(link);
        _link.clear();
        fieldErrors.remove('attachments');
      }
    });
  }

  Future<void> _submit() async {
    final valid = validate({
      'subject': _subject.text.trim().isEmpty
          ? 'Kasih judul singkat dulu, ya.'
          : null,
      'description': _description.text.trim().isEmpty
          ? 'Ceritain masalahnya biar bisa kami bantu.'
          : null,
    });
    // A link still in the box was meant to be sent
    if (_link.text.trim().isNotEmpty) _addLink();
    if (!valid || _link.text.trim().isNotEmpty) return;

    final auth = AuthScope.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    Ticket? created;
    await submit(() async {
      created = await auth.authorized(
        (token) => HelpdeskApi(auth.api).create(
          token,
          subject: _subject.text.trim(),
          description: _description.text.trim(),
          priority: _priority,
          images: _images,
          links: _links,
        ),
      );
    }, fields: {'subject', 'description', 'priority', 'attachments'});

    final ticket = created;
    if (ticket == null || !mounted) return;
    HapticFeedback.lightImpact();
    setState(() => _sent = true);
    showToast(
      messenger,
      title: 'Tiket terkirim',
      message: 'Tim kami bakal bales secepatnya, ya.',
    );
    // After the rebuild, so leaving no longer asks to discard
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => navigator.pop(ticket.id),
    );
  }

  Future<void> _leave() async {
    final discard = await showConfirmSheet(
      context,
      title: 'Buang tiket ini?',
      message: 'Yang udah kamu tulis bakal hilang.',
      confirmLabel: 'Ya, buang',
      danger: true,
    );
    if (discard && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    _wasDirty = _dirty;
    return PopScope(
      canPop: !_wasDirty && !submitting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !submitting) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Tiket baru'),
          backgroundColor: AppColors.secondary700,
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: Shake(trigger: rejections, child: _form()),
                    ),
                  ),
                ),
              ),
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.neutral50,
                  border: Border(top: BorderSide(color: AppColors.neutral400)),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  child: Center(
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: AppButton(
                        label: 'Kirim tiket',
                        iconRight: LucideIcons.sendHorizontal,
                        loading: submitting,
                        onPressed: _submit,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _form() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FormBanner(message: formError),
        const Text(
          'Pilih topiknya biar cepat, atau tulis sendiri.',
          style: TextStyle(color: AppColors.neutral900),
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final topic in _topics.entries)
              ActionChip(
                label: Text(topic.key),
                shape: const StadiumBorder(),
                backgroundColor: AppColors.neutral50,
                side: const BorderSide(color: AppColors.neutral500),
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onPressed: submitting ? null : () => _useTopic(topic.value),
              ),
          ],
        ),
        const SizedBox(height: 12),
        AppTextField(
          key: const Key('ticket-subject'),
          controller: _subject,
          label: 'Judul',
          icon: LucideIcons.type,
          enabled: !submitting,
          errorText: fieldErrors['subject'],
          maxLength: 200,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => clearError('subject'),
        ),
        const AppSectionTitle('Seberapa mendesak?'),
        for (final priority in TicketPriority.values) _priorityCard(priority),
        const SizedBox(height: 8),
        AppTextField(
          key: const Key('ticket-description'),
          controller: _description,
          label: 'Ceritain masalahnya',
          icon: LucideIcons.textAlignStart,
          enabled: !submitting,
          errorText: fieldErrors['description'],
          helperText: 'Apa yang terjadi, dan harusnya gimana?',
          maxLength: 5000,
          maxLines: 6,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.newline,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => clearError('description'),
        ),
        _attachments(),
      ],
    );
  }

  Widget _priorityCard(TicketPriority priority) {
    final selected = priority == _priority;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Pressable(
        child: MergeSemantics(
          child: Semantics(
            inMutuallyExclusiveGroup: true,
            checked: selected,
            child: Material(
              color: selected ? AppColors.primary100 : AppColors.neutral50,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: selected
                      ? AppColors.secondary600
                      : AppColors.neutral400,
                  width: selected ? 2 : 1,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                minTileHeight: 60,
                onTap: submitting
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        setState(() => _priority = priority);
                      },
                leading: CircleAvatar(
                  radius: 18,
                  backgroundColor: priority.tint,
                  child: Icon(
                    priority.icon,
                    size: 18,
                    color: AppColors.secondary900,
                  ),
                ),
                title: Text(
                  priority.label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary900,
                  ),
                ),
                subtitle: Text(
                  priority.hint,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.neutral900,
                  ),
                ),
                trailing: Icon(
                  selected ? LucideIcons.circleCheck : LucideIcons.circle,
                  color: selected
                      ? AppColors.secondary600
                      : AppColors.neutral700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _attachments() {
    final full = _count >= maxAttachments;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppSectionTitle('Tangkapan layar (opsional)'),
        Row(
          children: [
            const Expanded(
              child: Text(
                'JPG, PNG, WebP, atau GIF, maksimal 5 MB.',
                style: TextStyle(fontSize: 12, color: AppColors.neutral900),
              ),
            ),
            Text(
              '$_count / $maxAttachments',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.secondary900,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SmoothSize(
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final image in _images)
                _thumb(
                  name: image.name,
                  child: Image.memory(
                    image.bytes,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(LucideIcons.imageOff),
                  ),
                  onRemove: () => setState(() => _images.remove(image)),
                ),
              for (final link in _links)
                _thumb(
                  name: link,
                  child: const Icon(
                    LucideIcons.link,
                    color: AppColors.secondary600,
                  ),
                  onRemove: () => setState(() => _links.remove(link)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        AppButton(
          label: 'Tambah foto',
          iconLeft: LucideIcons.imagePlus,
          variant: AppButtonVariant.outline,
          onPressed: full || submitting ? null : _addPhotos,
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AppTextField(
                key: const Key('ticket-link'),
                controller: _link,
                label: 'Atau tempel tautan gambar',
                icon: LucideIcons.link,
                enabled: !full && !submitting,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.done,
                onSubmitted: _addLink,
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: 'Tambah tautan',
              onPressed: full || submitting ? null : _addLink,
              icon: const Icon(LucideIcons.plus),
            ),
          ],
        ),
        const SizedBox(height: 8),
        FormBanner(message: _attachmentError ?? fieldErrors['attachments']),
      ],
    );
  }

  Widget _thumb({
    required String name,
    required Widget child,
    required VoidCallback onRemove,
  }) {
    return SizedBox(
      width: 96,
      height: 96,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: ColoredBox(
                color: AppColors.primary200,
                child: Semantics(label: name, image: true, child: child),
              ),
            ),
          ),
          Positioned(
            right: 0,
            top: 0,
            child: IconButton(
              tooltip: 'Hapus $name',
              iconSize: 16,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.secondary900,
                foregroundColor: AppColors.neutral50,
                minimumSize: const Size(32, 32),
                padding: EdgeInsets.zero,
              ),
              onPressed: submitting ? null : onRemove,
              icon: const Icon(LucideIcons.x),
            ),
          ),
        ],
      ),
    );
  }
}
