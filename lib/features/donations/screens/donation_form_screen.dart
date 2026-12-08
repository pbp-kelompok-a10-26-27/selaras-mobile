import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../accounts/state/auth_scope.dart';
import '../data/donations_api.dart';
import '../models/donation_models.dart';
import '../utils/donation_input.dart';
import '../widgets/donation_widgets.dart';

class DonationFormScreen extends StatefulWidget {
  const DonationFormScreen({
    super.key,
    required this.campaign,
    required this.api,
  });
  final Campaign campaign;
  final DonationsApi api;

  @override
  State<DonationFormScreen> createState() => _DonationFormScreenState();
}

class _DonationFormScreenState extends State<DonationFormScreen> {
  final _amount = TextEditingController();
  final _message = TextEditingController();
  final _errors = <String, String>{};
  String? _summaryError;
  String? _proofName;
  Uint8List? _proof;
  bool _anonymous = false;
  bool _picking = false;
  bool _submitting = false;

  @override
  void dispose() {
    _amount.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _pickProof() async {
    setState(() => _picking = true);
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: proofExtensions,
      );
      if (!mounted || file == null) return;

      final size = await file.length();
      if (!mounted) return;
      final metadataError = size == null
          ? null
          : validateProof(file.name, size);
      if (metadataError != null) {
        _clearProof(metadataError);
        return;
      }
      final Uint8List bytes;
      if (size != null) {
        // On Web, this uses the bytes the picker already preloads. The stream
        // would fetch the blob URL again even when those bytes are available.
        bytes = await file.readAsBytes();
      } else {
        // Keep the read bounded when the picker cannot report the file size.
        final builder = BytesBuilder(copy: false);
        await for (final chunk in file.readAsByteStream()) {
          if (!mounted) return;
          if (builder.length + chunk.length > maxProofBytes) {
            _clearProof('Ukuran bukti maksimal 5 MiB.');
            return;
          }
          builder.add(chunk);
        }
        bytes = builder.takeBytes();
      }
      final error = validateProof(file.name, bytes.length, bytes);
      if (!mounted) return;
      if (error != null) {
        _clearProof(error);
        return;
      }
      setState(() {
        _proofName = file.name;
        _proof = bytes;
        _errors.remove('proof');
      });
    } on Object {
      if (mounted) _clearProof('File bukti tidak dapat dibaca.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _clearProof([String? error]) => setState(() {
    _proof = null;
    _proofName = null;
    _errors.remove('proof');
    if (error != null) _errors['proof'] = error;
  });

  void _clearError(String field) {
    if (_errors.containsKey(field)) setState(() => _errors.remove(field));
  }

  Future<void> _submit() async {
    if (_submitting || _picking) return;
    final auth = AuthScope.of(context);
    final token = auth.token;
    if (token == null) {
      openDonationLogin(context);
      return;
    }
    final proof = _proof;
    final amountError = validateAmount(_amount.text);
    setState(() {
      _summaryError = null;
      _errors.clear();
      if (amountError != null) _errors['amount'] = amountError;
      if (proof == null) _errors['proof'] = 'Unggah bukti transfer.';
      if (_message.text.trim().runes.length > 280) {
        _errors['message'] = 'Pesan maksimal 280 karakter.';
      }
    });
    if (_errors.isNotEmpty || proof == null) return;

    setState(() => _submitting = true);
    try {
      final receipt = await widget.api.create(
        token: token,
        campaign: widget.campaign.id,
        amount: normalizeAmount(_amount.text),
        proofName: _proofName!,
        proof: proof,
        message: _message.text.trim(),
        isAnonymous: _anonymous,
      );
      if (mounted) Navigator.of(context).pop(receipt);
    } on DonationsException catch (error) {
      if (error.statusCode == 401 && auth.token == token) await auth.expire();
      if (!mounted) return;
      setState(() {
        _errors.addAll(error.fields);
        _summaryError =
            error.fields['campaign'] ??
            error.fields['non_field_errors'] ??
            error.fields['detail'] ??
            (error.statusCode == null
                ? '${error.message} Periksa riwayat sebelum mengirim ulang.'
                : error.message);
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final signedIn = AuthScope.of(context).token != null;
    final errorStyle = TextStyle(color: theme.colorScheme.error);
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.neutralBorder),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Kirim donasi')),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DonationPanel(
                        color: AppColors.primary100,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Kampanye yang kamu dukung',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: AppColors.secondary700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            DonationHeading(widget.campaign.title),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      DonationPanel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Rincian donasi',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _amount,
                              enabled: !_submitting,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                border: inputBorder,
                                enabledBorder: inputBorder,
                                filled: true,
                                fillColor: AppColors.neutral300,
                                prefixText: 'Rp ',
                                labelText: 'Nominal donasi',
                                hintText: '75000,00',
                                errorText: _errors['amount'],
                                errorMaxLines: 3,
                              ),
                              onChanged: (_) => _clearError('amount'),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _message,
                              enabled: !_submitting,
                              maxLength: 280,
                              minLines: 2,
                              maxLines: 4,
                              decoration: InputDecoration(
                                border: inputBorder,
                                enabledBorder: inputBorder,
                                filled: true,
                                fillColor: AppColors.neutral300,
                                labelText: 'Pesan (opsional)',
                                errorText: _errors['message'],
                              ),
                              onChanged: (_) => _clearError('message'),
                            ),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Tampilkan sebagai Orang baik'),
                              subtitle: const Text(
                                'Nama akunmu disembunyikan di dinding donatur.',
                              ),
                              value: _anonymous,
                              onChanged: _submitting
                                  ? null
                                  : (value) => setState(() {
                                      _anonymous = value;
                                      _errors.remove('is_anonymous');
                                    }),
                            ),
                            if (_errors['is_anonymous'] case final error?)
                              Text(error, style: errorStyle),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      DonationPanel(
                        color: AppColors.neutral300,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Bukti transfer (wajib)',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            const Text('Gambar atau PDF, maksimal 5 MiB.'),
                            const SizedBox(height: 6),
                            const Text(
                              'Tujuan transfer belum tersedia di aplikasi.',
                              style: TextStyle(color: AppColors.textMuted),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _picking || _submitting
                                      ? null
                                      : _pickProof,
                                  icon: const Icon(Icons.attach_file),
                                  label: Text(
                                    _picking
                                        ? 'Membuka file…'
                                        : _proof == null
                                        ? 'Pilih file'
                                        : 'Ganti file',
                                  ),
                                ),
                                if (_proof != null)
                                  TextButton(
                                    onPressed: _picking || _submitting
                                        ? null
                                        : () => _clearProof(),
                                    child: const Text('Hapus file'),
                                  ),
                              ],
                            ),
                            if (_proofName case final name?) ...[
                              const SizedBox(height: 8),
                              DonationLabel(
                                name,
                                icon: Icons.check_circle_outline,
                                foreground: AppColors.secondary800,
                                background: AppColors.primary200,
                              ),
                            ],
                            if (_errors['proof'] case final error?)
                              Semantics(
                                liveRegion: true,
                                child: Text(error, style: errorStyle),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_summaryError case final error?)
                        Semantics(
                          liveRegion: true,
                          child: Text(error, style: errorStyle),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Material(
            color: AppColors.neutralBackground,
            child: SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_submitting)
                        const LinearProgressIndicator(
                          semanticsLabel: 'Mengirim donasi',
                        ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 48),
                        ),
                        onPressed: _submitting || _picking ? null : _submit,
                        child: Text(
                          _submitting
                              ? 'Mengirim…'
                              : signedIn
                              ? 'Kirim donasi'
                              : 'Masuk kembali',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
