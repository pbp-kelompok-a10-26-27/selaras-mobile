import 'package:flutter/material.dart';

import '../../accounts/state/auth_scope.dart';
import '../data/donations_api.dart';
import '../models/donation_models.dart';
import '../utils/donation_input.dart';
import '../widgets/donation_widgets.dart';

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
          ? DonationNotice(
              'Masuk untuk melihat riwayat donasimu.',
              action: TextButton(
                onPressed: () => openDonationLogin(context),
                child: const Text('Masuk'),
              ),
            )
          : DonationResults<List<DonationHistoryEntry>>(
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
    final (icon, color) = switch (donation.status) {
      DonationStatus.pending => (Icons.schedule, colors.tertiary),
      DonationStatus.approved => (Icons.check_circle_outline, colors.primary),
      DonationStatus.rejected => (Icons.cancel_outlined, colors.error),
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(entry.campaignTitle, style: theme.textTheme.titleMedium),
            Text(rupiah(donation.amountSen), style: theme.textTheme.titleSmall),
            Text(donationTimestamp(context, donation.createdAt)),
            Chip(
              avatar: Icon(icon, color: color),
              label: Text(donation.status.label),
            ),
            Text(
              donation.hasProof
                  ? 'Bukti transfer tercatat'
                  : 'Bukti transfer tidak tercatat',
            ),
            if (donation.status == DonationStatus.rejected &&
                entry.rejectionReason.isNotEmpty)
              Text(
                entry.rejectionReason,
                style: TextStyle(color: colors.error),
              ),
          ],
        ),
      ),
    );
  }
}
