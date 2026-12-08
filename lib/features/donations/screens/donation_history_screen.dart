import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../accounts/state/auth_scope.dart';
import '../data/donations_api.dart';
import '../models/donation_models.dart';
import '../utils/donation_input.dart';
import '../widgets/donation_widgets.dart';

const _historyHeading = Padding(
  padding: EdgeInsets.only(bottom: 16),
  child: DonationHeading(
    'Riwayat donasimu',
    description:
        'Lihat donasi yang sudah kamu kirim dan pantau status verifikasinya.',
  ),
);

class DonationHistoryScreen extends StatelessWidget {
  const DonationHistoryScreen({super.key, required this.api});
  final DonationsApi api;

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    final token = auth.token;
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat donasi')),
      body: token == null
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _historyHeading,
                        DonationNotice(
                          'Masuk untuk melihat riwayat donasimu.',
                          action: TextButton(
                            onPressed: () => openDonationLogin(context),
                            child: const Text('Masuk'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            )
          : DonationResults<List<DonationHistoryEntry>>(
              header: _historyHeading,
              reloadSignal: token,
              load: () async {
                try {
                  return await api.history(token);
                } on DonationsException catch (error) {
                  if (error.statusCode == 401 && auth.token == token) {
                    await auth.expire();
                  }
                  rethrow;
                }
              },
              items: (context, entries) => [
                if (entries.isEmpty)
                  const DonationNotice('Kamu belum memiliki riwayat donasi.'),
                if (entries.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: DonationPanel(
                      color: AppColors.primary100,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Total donasi disetujui'),
                          Text(
                            rupiah(
                              entries
                                  .where(
                                    (entry) =>
                                        entry.donation.status ==
                                        DonationStatus.approved,
                                  )
                                  .fold<int>(
                                    0,
                                    (total, entry) =>
                                        total + entry.donation.amountSen,
                                  ),
                            ),
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(
                                  color: AppColors.secondary800,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                for (final entry in entries) _HistoryCard(entry),
              ],
            ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard(this.entry);
  final DonationHistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final donation = entry.donation;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (icon, foreground, background) = switch (donation.status) {
      DonationStatus.pending => (
        Icons.schedule,
        AppColors.tertiary900,
        AppColors.tertiary200,
      ),
      DonationStatus.approved => (
        Icons.check_circle_outline,
        AppColors.secondary800,
        AppColors.primary200,
      ),
      DonationStatus.rejected => (
        Icons.cancel_outlined,
        colors.onErrorContainer,
        colors.errorContainer,
      ),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DonationPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              entry.campaignTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              rupiah(donation.amountSen),
              style: theme.textTheme.titleLarge?.copyWith(
                color: AppColors.secondary800,
              ),
            ),
            Text(
              donationTimestamp(context, donation.createdAt),
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 12),
            DonationLabel(
              donation.status.label,
              icon: icon,
              foreground: foreground,
              background: background,
            ),
            const SizedBox(height: 8),
            Text(
              donation.hasProof
                  ? 'Bukti transfer tercatat'
                  : 'Bukti transfer tidak tercatat',
              style: const TextStyle(color: AppColors.textMuted),
            ),
            if (donation.status == DonationStatus.rejected &&
                entry.rejectionReason.isNotEmpty) ...[
              const Divider(height: 20),
              Text(
                'Alasan penolakan',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colors.error,
                ),
              ),
              const SizedBox(height: 4),
              Text(entry.rejectionReason),
            ],
          ],
        ),
      ),
    );
  }
}
