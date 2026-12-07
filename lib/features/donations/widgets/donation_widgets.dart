import 'package:flutter/material.dart';

import '../../../core/navigation/route_names.dart';
import '../data/donations_api.dart';
import '../models/donation_models.dart';
import '../utils/donation_input.dart';

void openDonationLogin(BuildContext context) {
  Navigator.of(context).pushNamed(AppRoutes.login);
}

String donationDate(BuildContext context, DateTime value) =>
    MaterialLocalizations.of(context).formatMediumDate(value.toLocal());

String donationTimestamp(BuildContext context, DateTime value) {
  final time = TimeOfDay.fromDateTime(value.toLocal()).format(context);
  return '${donationDate(context, value)} · $time';
}

class DonationNotice extends StatelessWidget {
  const DonationNotice(this.message, {super.key, this.action});
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
    child: Column(
      children: [
        Text(message, textAlign: TextAlign.center),
        ?action,
      ],
    ),
  );
}

class DonationResults<T> extends StatefulWidget {
  const DonationResults({
    super.key,
    required this.load,
    required this.items,
    this.reloadSignal,
  });
  final Future<T> Function() load;
  final List<Widget> Function(BuildContext, T) items;
  final Object? reloadSignal;

  @override
  State<DonationResults<T>> createState() => _DonationResultsState<T>();
}

class _DonationResultsState<T> extends State<DonationResults<T>> {
  late Future<T> _result = widget.load();

  @override
  void didUpdateWidget(covariant DonationResults<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reloadSignal != widget.reloadSignal) _result = widget.load();
  }

  Future<void> _refresh() async {
    final request = widget.load();
    setState(() {
      _result = request;
    });
    try {
      await request;
    } on DonationsException {
      // The FutureBuilder displays the request error.
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: _result,
    builder: (context, snapshot) {
      final error = snapshot.error;
      final List<Widget> children;
      if (snapshot.connectionState != ConnectionState.done) {
        children = const [
          Padding(
            padding: EdgeInsets.all(32),
            child: Center(
              child: CircularProgressIndicator(semanticsLabel: 'Memuat donasi'),
            ),
          ),
        ];
      } else if (error != null) {
        children = [
          DonationNotice(
            error is DonationsException
                ? error.message
                : 'Gagal memuat data donasi.',
            action: TextButton(
              onPressed: _refresh,
              child: const Text('Coba lagi'),
            ),
          ),
        ];
      } else {
        children = widget.items(context, snapshot.data as T);
      }
      return RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            for (final child in children)
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: SizedBox(width: double.infinity, child: child),
                ),
              ),
          ],
        ),
      );
    },
  );
}

class CampaignImage extends StatelessWidget {
  const CampaignImage(this.campaign, {super.key});
  final Campaign campaign;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final fallback = ColoredBox(
      color: colors.primaryContainer,
      child: Center(
        child: Icon(
          Icons.eco_outlined,
          color: colors.onPrimaryContainer,
          size: 48,
        ),
      ),
    );
    final url = campaign.imageUrl;
    return AspectRatio(
      aspectRatio: 16 / 8,
      child: url == null || url.isEmpty
          ? fallback
          : Image.network(
              url,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => fallback,
              loadingBuilder: (_, child, event) =>
                  event == null ? child : fallback,
            ),
    );
  }
}

class CampaignProgress extends StatelessWidget {
  const CampaignProgress(this.campaign, {super.key});
  final Campaign campaign;

  @override
  Widget build(BuildContext context) {
    final progress = (campaign.progressPercent / 100).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(
              'Terkumpul ${rupiah(campaign.currentSen)}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Text('Target ${rupiah(campaign.targetSen)}'),
          ],
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: progress,
          minHeight: 8,
          borderRadius: BorderRadius.circular(8),
          semanticsLabel: 'Progres kampanye',
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            Text('${(progress * 100).toStringAsFixed(0)}%'),
            Text(
              campaign.acceptsDonations
                  ? 'Menerima donasi'
                  : 'Sedang tidak menerima donasi',
            ),
          ],
        ),
      ],
    );
  }
}
