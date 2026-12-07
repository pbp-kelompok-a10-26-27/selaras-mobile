import 'package:flutter/material.dart';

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
                borderRadius: BorderRadius.circular(12),
                child: CampaignImage(campaign),
              ),
              const SizedBox(height: 16),
              Text(campaign.title, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(campaign.description),
              const SizedBox(height: 16),
              CampaignProgress(campaign),
              if (campaign.startsAt case final date?)
                Text('Mulai ${donationDate(context, date)}'),
              if (campaign.endsAt case final date?)
                Text('Berakhir ${donationDate(context, date)}'),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: campaign.acceptsDonations
                    ? () => _donate(campaign)
                    : null,
                icon: const Icon(Icons.volunteer_activism_outlined),
                label: const Text('Donasi sekarang'),
              ),
              const SizedBox(height: 24),
              Text('Dinding donatur', style: theme.textTheme.titleLarge),
              if (detail.recentDonors.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Belum ada donasi terverifikasi.'),
                ),
              for (final donor in detail.recentDonors)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          donor.displayName,
                          style: theme.textTheme.titleSmall,
                        ),
                        Text(rupiah(donor.amountSen)),
                        if (donor.verifiedAt case final date?)
                          Text(donationTimestamp(context, date)),
                        if (donor.message.isNotEmpty) Text(donor.message),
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
