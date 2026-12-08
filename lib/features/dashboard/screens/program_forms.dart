import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_select_field.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/feedback.dart';
import '../../accounts/data/auth_api.dart';
import '../../accounts/screens/auth_form_mixin.dart';
import '../../accounts/state/auth_scope.dart';
import '../../accounts/utils/dates.dart';
import '../../accounts/widgets/badge_medal.dart';
import '../data/admin_api.dart';
import '../models/admin_models.dart';
import '../widgets/admin_widgets.dart';

const List<String> _icons = [
  'award', 'medal', 'trophy', 'crown', 'gem', 'star', 'sparkles', 'flame', //
  'zap', 'leaf', 'sprout', 'trees', 'recycle', 'droplets', 'sun', 'bike',
  'mountain', 'book-open', 'hand-heart', 'heart', 'message-circle',
  'shield-check',
];

const Map<String, String> _tones = {
  'primary': 'Hijau daun',
  'secondary': 'Hijau hutan',
  'tertiary': 'Merah muda',
  'gold': 'Emas',
};

/// `2026-12-01`, as the API wants dates.
String _isoDate(DateTime date) => date.toIso8601String().substring(0, 10);

DateTime get _today => DateUtils.dateOnly(DateTime.now());

/// Saving, deleting and the page around a program's fields.
mixin _ProgramForm<T extends StatefulWidget> on State<T>, AuthFormMixin<T> {
  AdminApi get api => AdminApi(AuthScope.of(context));

  /// Creates under [collection], or updates [item] when there is one.
  Future<void> save(
    String collection,
    String? item,
    Json body,
    Set<String> fields,
  ) async {
    final api = this.api;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final saved = await submit(
      () => api.call(
        item == null ? 'POST' : 'PATCH',
        item == null ? collection : '$collection$item/',
        body: body,
      ),
      fields: fields,
    );
    if (!saved) return;
    showToast(messenger, title: 'Tersimpan', message: 'Sip, udah masuk.');
    navigator.pop(true);
  }

  Future<void> remove(String path, String what) async {
    final api = this.api;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final sure = await showConfirmSheet(
      context,
      title: 'Hapus $what ini?',
      message: 'Yang udah dihapus nggak bisa dibalikin.',
      confirmLabel: 'Ya, hapus',
      danger: true,
    );
    if (!sure) return;
    try {
      await api.call('DELETE', path);
      showToast(messenger, title: 'Dihapus', message: 'Udah nggak ada lagi.');
      navigator.pop(true);
    } on AuthException catch (error) {
      if (error.isUnauthorized) return;
      showToast(
        messenger,
        type: ToastType.warning,
        title: 'Nggak bisa dihapus',
        message: error.message,
      );
    }
  }

  Widget page({
    required String title,
    required List<Widget> children,
    required VoidCallback onSave,
    VoidCallback? onDelete,
  }) => Scaffold(
    appBar: AppBar(
      title: Text(title),
      backgroundColor: AppColors.secondary700,
      actions: [
        if (onDelete != null)
          IconButton(
            tooltip: 'Hapus',
            onPressed: submitting ? null : onDelete,
            icon: const Icon(LucideIcons.trash2),
          ),
      ],
    ),
    body: AdminPage(
      children: [
        FormBanner(message: formError),
        for (final child in children)
          Padding(padding: const EdgeInsets.only(bottom: 14), child: child),
        AppButton(
          label: 'Simpan',
          iconLeft: LucideIcons.check,
          loading: submitting,
          onPressed: onSave,
        ),
      ],
    ),
  );

  Widget field(
    String key,
    String errorKey,
    TextEditingController controller,
    String label,
    IconData icon, {
    int? maxLength,
    int maxLines = 1,
    bool number = false,
  }) => AppTextField(
    key: Key(key),
    controller: controller,
    label: label,
    icon: icon,
    maxLength: maxLength,
    maxLines: maxLines,
    showCounter: false,
    enabled: !submitting,
    keyboardType: number ? TextInputType.number : null,
    textCapitalization: TextCapitalization.sentences,
    errorText: fieldErrors[errorKey],
    onChanged: (_) => clearError(errorKey),
  );

  Widget dateField(
    String label,
    DateTime value,
    ValueChanged<DateTime> onPicked, {
    String? error,
  }) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: submitting
        ? null
        : () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: value,
              firstDate: DateTime(2020),
              lastDate: DateTime(2100),
              helpText: label,
              cancelText: 'Batal',
              confirmText: 'Pilih',
            );
            if (picked != null && mounted) setState(() => onPicked(picked));
          },
    child: InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        errorText: error,
        errorMaxLines: 3,
        filled: true,
        fillColor: AppColors.neutral50,
        prefixIcon: const Icon(LucideIcons.calendar, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(formatDate(value)),
    ),
  );

  Widget publishSwitch(bool value, ValueChanged<bool> onChanged) =>
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        activeThumbColor: AppColors.secondary600,
        title: const Text('Terbitkan'),
        subtitle: const Text('Kalau mati, cuma admin yang lihat.'),
        value: value,
        onChanged: submitting ? null : (v) => setState(() => onChanged(v)),
      );

  Widget goalTypeField(String value, ValueChanged<String> onChanged) =>
      AppSelectField<String>(
        label: 'Cara dihitung',
        value: value,
        options: [
          for (final type in goalTypes.entries)
            SheetOption(value: type.key, label: type.value),
        ],
        onChanged: submitting ? null : (v) => setState(() => onChanged(v)),
      );

  static String? dateOrder(DateTime start, DateTime end) => end.isBefore(start)
      ? 'Tanggal selesai tidak boleh sebelum tanggal mulai.'
      : null;

  static String? positive(String text) => (int.tryParse(text.trim()) ?? 0) < 1
      ? 'Isi angka yang harus dicapai peserta.'
      : null;
}

class ChallengeForm extends StatefulWidget {
  /// `null` creates a new one.
  final AdminChallenge? challenge;

  const ChallengeForm({super.key, this.challenge});

  @override
  State<ChallengeForm> createState() => _ChallengeFormState();
}

class _ChallengeFormState extends State<ChallengeForm>
    with AuthFormMixin<ChallengeForm>, _ProgramForm<ChallengeForm> {
  late final AdminChallenge? _old = widget.challenge;
  late final _title = TextEditingController(text: _old?.title);
  late final _description = TextEditingController(text: _old?.description);
  late final _target = TextEditingController(
    text: _old?.goalTarget?.toString(),
  );
  late DateTime _start = _old?.startDate ?? _today;
  late DateTime _end = _old?.endDate ?? _today.add(const Duration(days: 13));
  late String _type = _old?.goalType ?? 'check_in';
  late int? _badge = _old?.badge;
  late bool _published = _old?.isPublished ?? true;
  List<AdminBadge> _badges = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadBadges());
  }

  /// Without them the form still saves, keeping the badge it has.
  Future<void> _loadBadges() async {
    if (!mounted) return;
    try {
      final badges = await api.get(
        'badges/',
        (json) => [
          for (final item in json['results'] as List<dynamic>)
            AdminBadge.fromJson(item as Json),
        ],
        query: {'page_size': '100'},
      );
      if (mounted) setState(() => _badges = badges);
    } on AuthException {
      // The select field just offers fewer choices
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _target.dispose();
    super.dispose();
  }

  void _save() {
    final counted = _type != 'check_in';
    final valid = validate({
      'title': _title.text.trim().isEmpty ? 'Judulnya diisi dulu, ya.' : null,
      'description': _description.text.trim().isEmpty
          ? 'Ceritain singkat isinya, ya.'
          : null,
      'goal_target': counted ? _ProgramForm.positive(_target.text) : null,
      'end_date': _ProgramForm.dateOrder(_start, _end),
    });
    if (!valid) return;
    save(
      'challenges/',
      _old?.slug,
      {
        'title': _title.text.trim(),
        'description': _description.text.trim(),
        'start_date': _isoDate(_start),
        'end_date': _isoDate(_end),
        'goal_type': _type,
        'goal_target': counted ? int.parse(_target.text.trim()) : null,
        'badge': _badge,
        'is_published': _published,
      },
      {'title', 'description', 'goal_target', 'end_date'},
    );
  }

  @override
  Widget build(BuildContext context) => page(
    title: _old == null ? 'Challenge baru' : 'Ubah challenge',
    onSave: _save,
    onDelete: _old == null
        ? null
        : () => remove('challenges/${_old.slug}/', 'challenge'),
    children: [
      field(
        'form-title',
        'title',
        _title,
        'Judul',
        LucideIcons.trophy,
        maxLength: 200,
      ),
      field(
        'form-description',
        'description',
        _description,
        'Deskripsi',
        LucideIcons.text,
        maxLines: 5,
      ),
      dateField('Mulai', _start, (v) => _start = v),
      dateField('Selesai', _end, (v) {
        _end = v;
        fieldErrors.remove('end_date');
      }, error: fieldErrors['end_date']),
      goalTypeField(_type, (v) => _type = v),
      if (_type != 'check_in')
        field(
          'form-target',
          'goal_target',
          _target,
          'Target per peserta',
          LucideIcons.target,
          number: true,
        ),
      AppSelectField<int?>(
        label: 'Lencana hadiah',
        value: _badge,
        options: [
          const SheetOption(value: null, label: 'Tanpa lencana'),
          for (final badge in _badges)
            SheetOption(value: badge.id, label: badge.name),
        ],
        onChanged: submitting ? null : (v) => setState(() => _badge = v),
      ),
      publishSwitch(_published, (v) => _published = v),
    ],
  );
}

class BadgeForm extends StatefulWidget {
  final AdminBadge? badge;

  const BadgeForm({super.key, this.badge});

  @override
  State<BadgeForm> createState() => _BadgeFormState();
}

class _BadgeFormState extends State<BadgeForm>
    with AuthFormMixin<BadgeForm>, _ProgramForm<BadgeForm> {
  late final AdminBadge? _old = widget.badge;
  late final _name = TextEditingController(text: _old?.name);
  late final _description = TextEditingController(text: _old?.description);
  late String _icon = _old?.icon ?? 'award';
  late String _tone = _old?.tone ?? 'primary';

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  void _save() {
    final valid = validate({
      'name': _name.text.trim().isEmpty ? 'Namanya diisi dulu, ya.' : null,
    });
    if (!valid) return;
    save(
      'badges/',
      _old?.slug,
      {
        'name': _name.text.trim(),
        'description': _description.text.trim(),
        'icon': _icon,
        'tone': _tone,
      },
      {'name', 'description'},
    );
  }

  @override
  Widget build(BuildContext context) => page(
    title: _old == null ? 'Lencana baru' : 'Ubah lencana',
    onSave: _save,
    onDelete: _old == null
        ? null
        : () => remove('badges/${_old.slug}/', 'lencana'),
    children: [
      Center(
        child: BadgeMedal.of(icon: _icon, tone: _tone),
      ),
      field(
        'form-title',
        'name',
        _name,
        'Nama lencana',
        LucideIcons.award,
        maxLength: 100,
      ),
      field(
        'form-description',
        'description',
        _description,
        'Deskripsi (opsional)',
        LucideIcons.text,
        maxLines: 3,
      ),
      Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          for (final icon in _icons)
            Semantics(
              button: true,
              selected: icon == _icon,
              label: 'Ikon $icon',
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: submitting ? null : () => setState(() => _icon = icon),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Opacity(
                    opacity: icon == _icon ? 1 : 0.4,
                    child: BadgeMedal.of(icon: icon, tone: _tone),
                  ),
                ),
              ),
            ),
        ],
      ),
      AppSelectField<String>(
        label: 'Warna',
        value: _tone,
        options: [
          for (final tone in _tones.entries)
            SheetOption(value: tone.key, label: tone.value),
        ],
        onChanged: submitting ? null : (v) => setState(() => _tone = v),
      ),
    ],
  );
}

class GoalForm extends StatefulWidget {
  final AdminGoal? goal;

  const GoalForm({super.key, this.goal});

  @override
  State<GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends State<GoalForm>
    with AuthFormMixin<GoalForm>, _ProgramForm<GoalForm> {
  late final AdminGoal? _old = widget.goal;
  late final _title = TextEditingController(text: _old?.title);
  late final _description = TextEditingController(text: _old?.description);
  late final _target = TextEditingController(text: _old?.target.toString());
  late DateTime _start = _old?.startDate ?? _today;
  late DateTime _end = _old?.endDate ?? _today.add(const Duration(days: 29));
  late String _type = _old?.goalType ?? 'articles_read';
  late bool _published = _old?.isPublished ?? true;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _target.dispose();
    super.dispose();
  }

  void _save() {
    final valid = validate({
      'title': _title.text.trim().isEmpty ? 'Judulnya diisi dulu, ya.' : null,
      'target': _ProgramForm.positive(_target.text),
      'end_date': _ProgramForm.dateOrder(_start, _end),
    });
    if (!valid) return;
    save(
      'goals/',
      _old?.id.toString(),
      {
        'title': _title.text.trim(),
        'description': _description.text.trim(),
        'goal_type': _type,
        'target': int.parse(_target.text.trim()),
        'start_date': _isoDate(_start),
        'end_date': _isoDate(_end),
        'is_published': _published,
      },
      {'title', 'description', 'target', 'end_date'},
    );
  }

  @override
  Widget build(BuildContext context) => page(
    title: _old == null ? 'Target baru' : 'Ubah target',
    onSave: _save,
    onDelete: _old == null ? null : () => remove('goals/${_old.id}/', 'target'),
    children: [
      field(
        'form-title',
        'title',
        _title,
        'Judul',
        LucideIcons.users,
        maxLength: 160,
      ),
      field(
        'form-description',
        'description',
        _description,
        'Deskripsi (opsional)',
        LucideIcons.text,
        maxLength: 300,
        maxLines: 3,
      ),
      goalTypeField(_type, (v) => _type = v),
      field(
        'form-target',
        'target',
        _target,
        'Target bersama',
        LucideIcons.target,
        number: true,
      ),
      dateField('Mulai', _start, (v) => _start = v),
      dateField('Selesai', _end, (v) {
        _end = v;
        fieldErrors.remove('end_date');
      }, error: fieldErrors['end_date']),
      publishSwitch(_published, (v) => _published = v),
    ],
  );
}
