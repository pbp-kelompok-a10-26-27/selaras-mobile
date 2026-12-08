import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/left_drawer.dart';
import '../data/donations_api.dart';
import '../models/donation_models.dart';
import '../widgets/donation_widgets.dart';
import 'campaign_detail_screen.dart';
import 'donation_history_screen.dart';

class DonationsScreen extends StatelessWidget {
  const DonationsScreen({super.key, this.api = const DonationsApi()});
  final DonationsApi api;

  void _openHistory(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => DonationHistoryScreen(api: api)),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Green Donations'),
      actions: [
        IconButton(
          tooltip: 'Riwayat donasi',
          icon: const Icon(Icons.history),
          onPressed: () => _openHistory(context),
        ),
      ],
    ),
    drawer: const LeftDrawer(),
    body: DonationResults<List<Campaign>>(
      load: api.campaigns,
      header: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: DonationPanel(
          color: AppColors.primary100,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const DonationHeading(
                'Dukung perubahan yang tumbuh.',
                description:
                    'Temukan kampanye lingkungan yang ingin kamu dukung.',
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _openHistory(context),
                icon: const Icon(Icons.history),
                label: const Text('Riwayat donasiku'),
              ),
            ],
          ),
        ),
      ),
      items: (context, campaigns) => [
        if (campaigns.isEmpty)
          const DonationNotice('Belum ada kampanye donasi.'),
        for (final campaign in campaigns)
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.neutralBorder),
            ),
            margin: const EdgeInsets.only(bottom: 16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) =>
                      CampaignDetailScreen(slug: campaign.slug, api: api),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CampaignImage(campaign, aspectRatio: 16 / 6),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          campaign.title,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: AppColors.secondary900,
                                fontWeight: FontWeight.w700,
                              ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          campaign.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 16),
                        CampaignProgress(campaign),
                        const SizedBox(height: 10),
                        const Row(
                          children: [
                            Flexible(
                              child: Text(
                                'Lihat kampanye',
                                style: TextStyle(
                                  color: AppColors.secondary700,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(
                              Icons.chevron_right,
                              color: AppColors.secondary700,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}
