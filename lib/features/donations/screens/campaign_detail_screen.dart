import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../accounts/state/auth_scope.dart';
import '../data/donations_api.dart';
import '../models/donation_models.dart';
import '../utils/donation_input.dart';
import '../widgets/donation_widgets.dart';
import 'donation_form_screen.dart';

class CampaignDetailScreen extends StatefulWidget {
  const CampaignDetailScreen({
    super.key,
    required this.slug,
    required this.api,
  });
  final String slug;
  final DonationsApi api;

  @override
  State<CampaignDetailScreen> createState() => _CampaignDetailScreenState();
}

class _CampaignDetailScreenState extends State<CampaignDetailScreen> {
  int _revision = 0;

  Future<void> _donate(Campaign campaign) async {
    if (AuthScope.of(context).token == null) {
      openDonationLogin(context);
      return;
    }
    final receipt = await Navigator.of(context).push<DonationReceipt>(
      MaterialPageRoute(
        builder: (_) => DonationFormScreen(campaign: campaign, api: widget.api),
      ),
    );
    if (!mounted || receipt == null) return;
    setState(() => _revision++);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Donasi tercatat dan sedang menunggu verifikasi admin.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detail kampanye')),
    body: DonationResults<CampaignDetail>(
      load: () => widget.api.campaign(widget.slug),
      reloadSignal: _revision,
      items: (context, detail) {
        final campaign = detail.campaign;
        final theme = Theme.of(context);
        return [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: CampaignImage(campaign),
              ),
              const SizedBox(height: 16),
              DonationHeading(campaign.title),
              const SizedBox(height: 16),
              DonationPanel(
                color: AppColors.primary100,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CampaignProgress(campaign),
                    if (campaign.startsAt != null ||
                        campaign.endsAt != null) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          if (campaign.startsAt case final date?)
                            Text('Mulai ${donationDate(context, date)}'),
                          if (campaign.endsAt case final date?)
                            Text('Berakhir ${donationDate(context, date)}'),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: campaign.acceptsDonations
                          ? () => _donate(campaign)
                          : null,
                      icon: const Icon(Icons.volunteer_activism_outlined),
                      label: const Text('Donasi sekarang'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text('Tentang kampanye', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(campaign.description, style: const TextStyle(height: 1.55)),
              const SizedBox(height: 24),
              Text('Dinding donatur', style: theme.textTheme.titleLarge),
              const SizedBox(height: 10),
              if (detail.recentDonors.isEmpty)
                const DonationNotice('Belum ada donasi terverifikasi.'),
              for (final donor in detail.recentDonors)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: DonationPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const CircleAvatar(
                              radius: 16,
                              backgroundColor: AppColors.primary100,
                              foregroundColor: AppColors.secondary700,
                              child: Icon(Icons.favorite_border, size: 16),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    donor.displayName,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    rupiah(donor.amountSen),
                                    style: const TextStyle(
                                      color: AppColors.secondary700,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (donor.verifiedAt case final date?)
                                    Text(
                                      donationTimestamp(context, date),
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: AppColors.textMuted,
                                          ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (donor.message.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            donor.message,
                            style: const TextStyle(height: 1.45),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ];
      },
    ),
  );
}
