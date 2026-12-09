import 'package:flutter/foundation.dart';

import '../../accounts/data/auth_api.dart';
import '../../accounts/state/auth_controller.dart';
import '../data/personalization_api.dart';
import '../models/personalization.dart';

/// The questions, in order. The last one saves.
enum PersonalizationStep { profile, gender, age, profession, interests }

/// The state of the step-by-step personalisation after sign-up.
class PersonalizationController extends ChangeNotifier {
  final AuthController auth;
  final PersonalizationApi api;

  PersonalizationController(this.auth)
    : api = PersonalizationApi(auth.api),
      _answers = auth.user == null
          ? const PersonalizationAnswers()
          : PersonalizationAnswers.fromUser(auth.user!);

  PersonalizationAnswers _answers;
  PersonalizationOptions? _options;
  String? _optionsError;
  bool _loadingOptions = false;
  int _index = 0;
  bool _saving = false;
  bool _done = false;
  String? _error;
  bool _disposed = false;

  PersonalizationAnswers get answers => _answers;
  PersonalizationOptions? get options => _options;

  /// Why the options could not be loaded.
  String? get optionsError => _optionsError;
  bool get loadingOptions => _loadingOptions;

  int get index => _index;
  int get total => PersonalizationStep.values.length;
  PersonalizationStep get step => PersonalizationStep.values[_index];
  bool get isFirst => _index == 0;
  bool get isLast => _index == total - 1;

  bool get saving => _saving;

  /// Saved: the steps are over and only the summary is left.
  bool get done => _done;

  /// Why the last save failed.
  String? get error => _error;

  /// Whether the current step has something picked (the profile step always
  /// counts: it shows what is already there).
  bool get answered => switch (step) {
    PersonalizationStep.profile => true,
    PersonalizationStep.gender => _answers.gender.isNotEmpty,
    PersonalizationStep.age => _answers.ageGroup.isNotEmpty,
    PersonalizationStep.profession => _answers.profession.isNotEmpty,
    PersonalizationStep.interests => _answers.interests.isNotEmpty,
  };

  Future<void> loadOptions() async {
    if (_loadingOptions || _options != null) return;
    _loadingOptions = true;
    _optionsError = null;
    _notify();
    try {
      _options = await api.options();
    } on AuthException catch (error) {
      _optionsError = error.message;
    } finally {
      _loadingOptions = false;
      _notify();
    }
  }

  /// Picking the chosen one again takes it back.
  void pickGender(String value) =>
      _set(_answers.copyWith(gender: _answers.gender == value ? '' : value));

  void pickAge(String value) => _set(
    _answers.copyWith(ageGroup: _answers.ageGroup == value ? '' : value),
  );

  void pickProfession(String value) => _set(
    _answers.copyWith(profession: _answers.profession == value ? '' : value),
  );

  void toggleInterest(String slug) {
    final interests = {..._answers.interests};
    if (!interests.remove(slug)) interests.add(slug);
    _set(_answers.copyWith(interests: interests));
  }

  void next() {
    if (isLast || _saving) return;
    _index++;
    _notify();
  }

  void back() {
    if (isFirst || _saving) return;
    _index--;
    _error = null;
    _notify();
  }

  /// Saves everything answered; nothing answered is a skip, which still counts
  /// as done. Returns whether it worked, with [error] set when not.
  Future<bool> finish() async {
    if (_saving) return false;
    _saving = true;
    _error = null;
    _notify();
    try {
      final user = await auth.authorized((token) => api.save(token, _answers));
      await auth.updateUser(user);
      _done = true;
      return true;
    } on AuthException catch (error) {
      _error = error.message;
      return false;
    } finally {
      _saving = false;
      _notify();
    }
  }

  void _set(PersonalizationAnswers answers) {
    _answers = answers;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
