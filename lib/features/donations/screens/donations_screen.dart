import 'package:flutter/material.dart';

import '../../../core/widgets/left_drawer.dart';
import '../data/donations_api.dart';
import '../models/donation_models.dart';
import '../widgets/donation_widgets.dart';
import 'campaign_detail_screen.dart';
import 'donation_history_screen.dart';

class DonationsScreen extends StatelessWidget {
  const DonationsScreen({super.key, this.api = const DonationsApi()});
  final DonationsApi api;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Green Donations'),
      actions: [
        IconButton(
          tooltip: 'Riwayat donasi',
          icon: const Icon(Icons.history),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => DonationHistoryScreen(api: api),
            ),
          ),
        ),
      ],
    ),
    drawer: const LeftDrawer(),
    body: DonationResults<List<Campaign>>(
      load: api.campaigns,
      items: (context, campaigns) => [
        if (campaigns.isEmpty)
          const DonationNotice('Belum ada kampanye donasi.'),
        for (final campaign in campaigns)
          Card(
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
                  CampaignImage(campaign),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          campaign.title,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          campaign.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 16),
                        CampaignProgress(campaign),
                        const SizedBox(height: 10),
                        const Text('Lihat kampanye ›'),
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
