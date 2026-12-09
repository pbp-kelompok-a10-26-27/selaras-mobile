import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/motion.dart';
import '../../accounts/data/auth_api.dart';
import '../../accounts/state/auth_controller.dart';
import '../../accounts/state/auth_scope.dart';
import '../../accounts/state/profile_controller.dart';
import '../../accounts/widgets/photo_flow.dart';
import '../../accounts/widgets/success_check.dart';
import '../models/personalization.dart';
import '../state/personalization_controller.dart';
import '../widgets/choice_tile.dart';
import '../widgets/profile_preview.dart';

/// Right after sign-up: a few friendly questions (all optional) so Beranda can
/// fit the person. A live card shows how they will look in SELARAS.
class PersonalizationScreen extends StatefulWidget {
  const PersonalizationScreen({super.key});

  @override
  State<PersonalizationScreen> createState() => _PersonalizationScreenState();
}

class _PersonalizationScreenState extends State<PersonalizationScreen> {
  PersonalizationController? _flow;
  ProfileController? _profile;
  late final TextEditingController _name;
  bool _savingName = false;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_flow != null) return;
    final auth = AuthScope.of(context);
    _name.text = auth.user?.firstName ?? '';
    final flow = _flow = PersonalizationController(auth);
    _profile = ProfileController(auth);
    WidgetsBinding.instance.addPostFrameCallback((_) => flow.loadOptions());
  }

  @override
  void dispose() {
    _name.dispose();
    _flow?.dispose();
    _profile?.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    final flow = _flow!;
    if (flow.step == PersonalizationStep.profile && !await _saveName()) return;
    if (flow.isLast) {
      await flow.finish();
    } else {
      flow.next();
    }
  }

  /// Saves the name when it was changed. False means it could not be saved.
  Future<bool> _saveName() async {
    final auth = AuthScope.of(context);
    final user = auth.user;
    final name = _name.text.trim();
    if (user == null || name == user.firstName) return true;
    setState(() {
      _savingName = true;
      _nameError = null;
    });
    try {
      await _profile!.save(
        firstName: name,
        lastName: user.lastName,
        email: user.email,
        bio: user.bio,
      );
      return true;
    } on AuthException catch (error) {
      if (mounted) setState(() => _nameError = error.message);
      return false;
    } finally {
      if (mounted) setState(() => _savingName = false);
    }
  }

  void _back() {
    final flow = _flow!;
    if (flow.isFirst || flow.done) {
      Navigator.pop(context);
    } else {
      flow.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    final flow = _flow!;

    return ListenableBuilder(
      listenable: Listenable.merge([flow, _name]),
      builder: (context, _) => PopScope(
        canPop: flow.isFirst || flow.done,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) flow.back();
        },
        child: Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  children: [
                    _topBar(flow),
                    Expanded(child: _content(auth, flow)),
                    _bottomBar(flow),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar(PersonalizationController flow) {
    if (flow.done) return const SizedBox(height: 16);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
      child: Row(
        children: [
          IconButton(
            key: const Key('personal-back'),
            tooltip: 'Kembali',
            icon: const Icon(LucideIcons.arrowLeft),
            onPressed: flow.saving ? null : _back,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Langkah ${flow.index + 1} dari ${flow.total}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.neutral900,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    for (var i = 0; i < flow.total; i++)
                      Expanded(
                        child: AnimatedContainer(
                          duration: reduceMotion(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 250),
                          height: 6,
                          margin: EdgeInsets.only(
                            right: i == flow.total - 1 ? 0 : 6,
                          ),
                          decoration: BoxDecoration(
                            color: i <= flow.index
                                ? AppColors.secondary600
                                : AppColors.neutral400,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<String> _chips(PersonalizationController flow) {
    final options = flow.options;
    final answers = flow.answers;
    if (options == null) return const [];
    return [
      ?options.labelOf(options.genders, answers.gender),
      ?options.labelOf(options.ageGroups, answers.ageGroup),
      ?options.labelOf(options.professions, answers.profession),
      for (final interest in options.interests)
        if (answers.interests.contains(interest.slug)) interest.name,
    ];
  }

  Widget _content(AuthController auth, PersonalizationController flow) {
    final user = auth.user;
    final typed = _name.text.trim();
    final preview = ProfilePreview(
      name: typed.isNotEmpty ? typed : (user?.name ?? 'Sobat Hijau'),
      username: user?.username ?? '',
      avatarUrl: user?.avatarUrl ?? '',
      chips: _chips(flow),
      showCaption: flow.isFirst || flow.done,
      onPhotoTap: flow.isFirst
          ? () => changeProfilePhoto(context, _profile!)
          : null,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        if (flow.done)
          _done(preview)
        else ...[
          preview,
          const SizedBox(height: 22),
          AnimatedSwitcher(
            duration: reduceMotion(context)
                ? Duration.zero
                : const Duration(milliseconds: 250),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0.05, 0),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
            child: KeyedSubtree(key: ValueKey(flow.step), child: _step(flow)),
          ),
          FormBanner(message: flow.error),
        ],
      ],
    );
  }

  Widget _heading(String title, String subtitle) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.secondary900,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: const TextStyle(color: AppColors.neutral900)),
      ],
    ),
  );

  Widget _step(PersonalizationController flow) {
    if (flow.step == PersonalizationStep.profile) return _profileStep();

    final options = flow.options;
    if (options == null) {
      if (flow.optionsError != null) {
        return AppMessageState.error(
          message: flow.optionsError!,
          onRetry: flow.loadOptions,
        );
      }
      return const Column(
        children: [
          AppSkeleton(height: 72),
          SizedBox(height: 10),
          AppSkeleton(height: 72),
        ],
      );
    }

    final answers = flow.answers;
    return switch (flow.step) {
      PersonalizationStep.gender => _grid(
        'Kamu termasuk yang mana?',
        'Biar sapaan dan rekomendasinya pas buat kamu.',
        options.genders,
        {answers.gender},
        flow.pickGender,
      ),
      PersonalizationStep.age => _grid(
        'Berapa usiamu?',
        'Kami pilihin bacaan yang cocok buat usiamu.',
        options.ageGroups,
        {answers.ageGroup},
        flow.pickAge,
      ),
      PersonalizationStep.profession => _grid(
        'Sehari-hari kamu jadi apa?',
        'Biar tantangan dan tips-nya nyambung sama harimu.',
        options.professions,
        {answers.profession},
        flow.pickProfession,
      ),
      _ => _interests(options, answers, flow),
    };
  }

  Widget _profileStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _heading(
        'Kenalan dulu, yuk',
        'Tap fotonya buat ganti, terus tulis nama panggilanmu.',
      ),
      AppTextField(
        key: const Key('personal-name'),
        controller: _name,
        label: 'Nama panggilan',
        icon: LucideIcons.user,
        enabled: !_savingName,
        errorText: _nameError,
        maxLength: 30,
        showCounter: false,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        helperText:
            'Username-mu tetap @${AuthScope.of(context).user?.username}.',
        onChanged: (_) => setState(() => _nameError = null),
        onSubmitted: _next,
      ),
    ],
  );

  Widget _grid(
    String title,
    String subtitle,
    List<Choice> choices,
    Set<String> selected,
    ValueChanged<String> onPick,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _heading(title, subtitle),
      LayoutBuilder(
        builder: (context, box) {
          final width = (box.maxWidth - 12) / 2;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final choice in choices)
                SizedBox(
                  width: width,
                  child: ChoiceTile(
                    value: choice.value,
                    label: choice.label,
                    selected: selected.contains(choice.value),
                    onTap: () => onPick(choice.value),
                  ),
                ),
            ],
          );
        },
      ),
    ],
  );

  Widget _interests(
    PersonalizationOptions options,
    PersonalizationAnswers answers,
    PersonalizationController flow,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _heading(
        'Apa yang bikin kamu semangat?',
        'Pilih sebanyak yang kamu suka. Berandamu bakal ngikutin.',
      ),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final interest in options.interests)
            ChoiceTile(
              value: interest.slug,
              label: interest.name,
              selected: answers.interests.contains(interest.slug),
              pill: true,
              onTap: () => flow.toggleInterest(interest.slug),
            ),
        ],
      ),
    ],
  );

  Widget _done(Widget preview) => Column(
    children: [
      const SizedBox(height: 8),
      const SizedBox(height: 120, child: SuccessCheck()),
      const SizedBox(height: 12),
      Semantics(
        header: true,
        child: const Text(
          'Berandamu udah disesuaikan!',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.secondary900,
          ),
        ),
      ),
      const SizedBox(height: 6),
      const Text(
        'Mulai sekarang, bacaan dan rekomendasi bakal lebih pas buat kamu. '
        'Bisa diubah kapan aja.',
        textAlign: TextAlign.center,
        style: TextStyle(height: 1.5, color: AppColors.neutral900),
      ),
      const SizedBox(height: 22),
      preview,
    ],
  );

  Widget _bottomBar(PersonalizationController flow) {
    final label = flow.done
        ? 'Mulai jelajah'
        : flow.isLast
        ? 'Selesai'
        : flow.answered
        ? 'Lanjut'
        : 'Lewati';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: AppButton(
        label: label,
        iconRight: flow.done ? LucideIcons.compass : LucideIcons.arrowRight,
        loading: flow.saving || _savingName,
        variant: !flow.done && !flow.isLast && !flow.answered
            ? AppButtonVariant.outline
            : AppButtonVariant.primary,
        onPressed: flow.done ? () => Navigator.pop(context, true) : _next,
      ),
    );
  }
}
