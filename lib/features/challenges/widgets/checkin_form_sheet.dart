import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../data/challenges_api.dart';
import '../models/challenge.dart';
import '../utils/challenge_formatters.dart';

/// Opens the daily check-in modal bottom sheet and returns the API result
/// when submitted, or `null` if cancelled.
Future<CheckInSubmissionResult?> showCheckInFormSheet(
  BuildContext context, {
  required DateTime today,
  required bool isEditing,
  String initialNotes = '',
  required Future<CheckInSubmissionResult> Function(String notes) onSubmit,
}) {
  return showModalBottomSheet<CheckInSubmissionResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.neutral50,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (context) => _CheckInFormSheet(
      today: today,
      isEditing: isEditing,
      initialNotes: initialNotes,
      onSubmit: onSubmit,
    ),
  );
}

class _CheckInFormSheet extends StatefulWidget {
  final DateTime today;
  final bool isEditing;
  final String initialNotes;
  final Future<CheckInSubmissionResult> Function(String notes) onSubmit;

  const _CheckInFormSheet({
    required this.today,
    required this.isEditing,
    required this.initialNotes,
    required this.onSubmit,
  });

  @override
  State<_CheckInFormSheet> createState() => _CheckInFormSheetState();
}

class _CheckInFormSheetState extends State<_CheckInFormSheet> {
  static const int _maxNotesLength = 500;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _notesController = TextEditingController(
    text: widget.initialNotes,
  );
  bool _submitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      final result = await widget.onSubmit(_notesController.text.trim());
      if (!mounted) return;
      Navigator.of(context).pop(result);
    } on ChallengesException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.fieldErrors['notes'] ?? error.message;
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.neutral500,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.isEditing
                    ? 'Ubah catatan hari ini'
                    : 'Catat progres hari ini',
                style: AppFonts.heading.copyWith(
                  fontSize: 22,
                  color: AppColors.foreground,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Tanggal check-in',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.secondary900,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.neutral400),
                ),
                child: Row(
                  children: [
                    const Icon(
                      LucideIcons.calendar,
                      size: 16,
                      color: AppColors.secondary600,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        ChallengeFormatters.fullDateWithWeekday(widget.today),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.secondary900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Refleksi aksi hari ini (opsional)',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.secondary900,
                ),
              ),
              const SizedBox(height: 6),
              TextFormField(
                key: const Key('checkin-notes-field'),
                controller: _notesController,
                enabled: !_submitting,
                maxLines: 4,
                maxLength: _maxNotesLength,
                decoration: InputDecoration(
                  hintText: 'Apa yang kamu lakukan hari ini untuk bumi?',
                  hintStyle: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.neutral700,
                  ),
                  filled: true,
                  fillColor: AppColors.neutral50,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.neutral400),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.neutral400),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: AppColors.primary500,
                      width: 1.5,
                    ),
                  ),
                ),
                validator: (value) {
                  if (value != null && value.trim().length > _maxNotesLength) {
                    return 'Catatan maksimal $_maxNotesLength karakter.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 4),
              const Text(
                'Catatan ini tersimpan di riwayat check-in kamu.',
                style: TextStyle(fontSize: 12, color: AppColors.neutral800),
              ),
              if (_errorMessage != null && _errorMessage!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.tertiary200,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.tertiary300),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        LucideIcons.circleAlert,
                        size: 16,
                        color: AppColors.tertiary900,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.tertiary900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _submitting
                          ? null
                          : () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.secondary800,
                        side: const BorderSide(color: AppColors.neutral400),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      key: const Key('checkin-submit-button'),
                      onPressed: _submitting ? null : _handleSubmit,
                      icon: _submitting
                          ? const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(LucideIcons.save, size: 16),
                      label: const Text('Simpan progres'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.secondary700,
                        foregroundColor: AppColors.neutral50,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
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
}
