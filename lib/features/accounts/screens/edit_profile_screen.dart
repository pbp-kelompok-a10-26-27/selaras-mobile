import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_progress_bar.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/motion.dart';
import '../models/app_user.dart';
import '../state/auth_scope.dart';
import '../state/profile_controller.dart';
import '../utils/validators.dart';
import '../widgets/profile_avatar.dart';
import 'auth_form_mixin.dart';

/// Edit name, email and bio. The route argument may name the API field to
/// start on, e.g. `bio`.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen>
    with AuthFormMixin {
  static const _fields = ['first_name', 'last_name', 'email', 'bio'];

  final _text = {for (final name in _fields) name: TextEditingController()};
  final _focus = {for (final name in _fields) name: FocusNode()};
  AppUser? _saved;
  ProfileController? _profile;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_profile != null) return;
    final auth = AuthScope.of(context);
    _profile = ProfileController(auth);
    _saved = auth.user;
    _fill();
    final start = ModalRoute.of(context)?.settings.arguments;
    if (_focus.containsKey(start)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus[start]!.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    for (final controller in _text.values) {
      controller.dispose();
    }
    for (final node in _focus.values) {
      node.dispose();
    }
    _profile?.dispose();
    super.dispose();
  }

  Map<String, String> get _savedValues => {
    'first_name': _saved?.firstName ?? '',
    'last_name': _saved?.lastName ?? '',
    'email': _saved?.email ?? '',
    'bio': _saved?.bio ?? '',
  };

  String _value(String field) => _text[field]!.text.trim();

  int get _changes => _savedValues.entries
      .where((saved) => _value(saved.key) != saved.value)
      .length;

  bool get _dirty => _changes > 0;

  /// Puts the saved values in the fields.
  void _fill() {
    for (final saved in _savedValues.entries) {
      _text[saved.key]!.text = saved.value;
    }
  }

  void _revert() {
    setState(() {
      _fill();
      fieldErrors.clear();
      formError = null;
    });
  }

  Future<void> _save() async {
    if (!validate({'email': AuthValidators.email(_value('email'))})) return;

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await submit(
      () => _profile!.save(
        firstName: _value('first_name'),
        lastName: _value('last_name'),
        email: _value('email'),
        bio: _value('bio'),
      ),
      fields: _fields.toSet(),
    );
    if (!ok) return;

    navigator.pop();
    showToast(
      messenger,
      title: 'Sip, profilmu udah kesimpan',
      message: 'Perubahanmu langsung kelihatan.',
    );
  }

  Future<void> _confirmDiscard() async {
    final navigator = Navigator.of(context);
    final discard = await showConfirmSheet(
      context,
      title: 'Buang perubahan?',
      message: 'Yang udah kamu ketik belum disimpan, lho.',
      confirmLabel: 'Buang',
      cancelLabel: 'Lanjut edit',
      danger: true,
    );
    if (discard) navigator.pop();
  }

  Widget _field(
    String name,
    String label,
    IconData icon, {
    TextInputType? keyboardType,
    TextCapitalization capitalization = TextCapitalization.none,
    TextInputAction action = TextInputAction.next,
    int? maxLength,
    int maxLines = 1,
    String? helper,
    Iterable<String>? autofill,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AppTextField(
        key: Key('profile-${name.replaceAll('_', '-')}'),
        controller: _text[name]!,
        focusNode: _focus[name],
        label: label,
        icon: icon,
        enabled: !submitting,
        errorText: fieldErrors[name],
        keyboardType: keyboardType,
        textCapitalization: capitalization,
        textInputAction: action,
        maxLength: maxLength,
        // Only the bio is short enough for the count to matter
        showCounter: name == 'bio',
        maxLines: maxLines,
        helperText: helper,
        autofillHints: autofill,
        onChanged: (_) => clearError(name),
      ),
    );
  }

  /// First and last name, side by side when there is room.
  Widget _names() {
    final first = _field(
      'first_name',
      'Nama depan',
      LucideIcons.user,
      capitalization: TextCapitalization.words,
      maxLength: 150,
      autofill: const [AutofillHints.givenName],
    );
    final last = _field(
      'last_name',
      'Nama belakang',
      LucideIcons.userRound,
      capitalization: TextCapitalization.words,
      maxLength: 150,
      autofill: const [AutofillHints.familyName],
    );

    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth < 480
          ? Column(children: [first, last])
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: first),
                const SizedBox(width: 12),
                Expanded(child: last),
              ],
            ),
    );
  }

  /// How the profile will look, updating with every keystroke.
  Widget _preview() {
    final saved = _saved;
    final first = _value('first_name');
    final last = _value('last_name');
    final bio = _value('bio');
    final name = '$first $last'.trim();
    final filled = _fields.where((field) => _value(field).isNotEmpty).length;
    final percent = (filled / _fields.length * 100).round();

    return AppCard(
      key: const Key('profile-preview'),
      child: Column(
        children: [
          Row(
            children: [
              ProfileAvatar(
                user: AppUser(
                  id: saved?.id ?? '',
                  username: saved?.username ?? '',
                  email: _value('email'),
                  firstName: first,
                  lastName: last,
                  avatarUrl: saved?.avatarUrl ?? '',
                ),
                percent: percent,
                size: 64,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? saved?.username ?? '' : name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.secondary900,
                      ),
                    ),
                    Text(
                      bio.isEmpty ? 'Belum ada bio. Isi, yuk!' : bio,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: AppColors.neutral900,
                        fontStyle: bio.isEmpty ? FontStyle.italic : null,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AppProgressBar(value: percent / 100, label: 'Kelengkapan profil'),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '$percent% lengkap',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.secondary700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dirty = _dirty;

    return PopScope(
      canPop: !dirty && !submitting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !submitting) _confirmDiscard();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Edit profil'),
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
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _preview(),
                          const SizedBox(height: 8),
                          Text(
                            'Username @${_saved?.username ?? ''} nggak bisa '
                            'diganti, ya.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.neutral900,
                            ),
                          ),
                          const SizedBox(height: 18),
                          FormBanner(message: formError),
                          Shake(
                            trigger: rejections,
                            child: Column(
                              children: [
                                _names(),
                                _field(
                                  'email',
                                  'Alamat email',
                                  LucideIcons.mail,
                                  keyboardType: TextInputType.emailAddress,
                                  autofill: const [AutofillHints.email],
                                ),
                                _field(
                                  'bio',
                                  'Bio',
                                  LucideIcons.pencil,
                                  capitalization: TextCapitalization.sentences,
                                  action: TextInputAction.newline,
                                  keyboardType: TextInputType.multiline,
                                  maxLength: 200,
                                  maxLines: 4,
                                  helper:
                                      'Ceritain kamu dan kebiasaan hijaumu, '
                                      'singkat aja.',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              _saveBar(dirty),
            ],
          ),
        ),
      ),
    );
  }

  /// Stays above the keyboard and always says whether there is anything to save.
  Widget _saveBar(bool dirty) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.neutral50,
        border: Border(top: BorderSide(color: AppColors.neutral400)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Text(
                    dirty
                        ? '$_changes perubahan belum disimpan'
                        : 'Belum ada yang diubah',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.neutral900,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (dirty) ...[
                      Expanded(
                        child: AppButton(
                          label: 'Balikin',
                          variant: AppButtonVariant.outline,
                          onPressed: submitting ? null : _revert,
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: AppButton(
                        label: 'Simpan',
                        loading: submitting,
                        onPressed: dirty ? _save : null,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
