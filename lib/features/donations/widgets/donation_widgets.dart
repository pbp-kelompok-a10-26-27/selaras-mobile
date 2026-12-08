import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../core/theme/app_fonts.dart';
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

class DonationPanel extends StatelessWidget {
  const DonationPanel({
    super.key,
    required this.child,
    this.color = AppColors.neutralBackground,
  });
  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: AppColors.neutralBorder),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Padding(padding: const EdgeInsets.all(16), child: child),
  );
}

class DonationHeading extends StatelessWidget {
  const DonationHeading(this.title, {super.key, this.description});
  final String title;
  final String? description;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Semantics(
        header: true,
        child: Text(
          title,
          style: AppFonts.heading.copyWith(
            fontSize: 30,
            color: AppColors.secondary900,
          ),
        ),
      ),
      if (description case final value?) ...[
        const SizedBox(height: 6),
        Text(value, style: const TextStyle(color: AppColors.textMuted)),
      ],
    ],
  );
}

class DonationLabel extends StatelessWidget {
  const DonationLabel(
    this.label, {
    super.key,
    required this.icon,
    required this.foreground,
    required this.background,
  });
  final String label;
  final IconData icon;
  final Color foreground, background;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: foreground),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: TextStyle(color: foreground, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    ),
  );
}

class DonationNotice extends StatelessWidget {
  const DonationNotice(
    this.message, {
    super.key,
    this.action,
    this.icon = Icons.volunteer_activism_outlined,
  });
  final String message;
  final Widget? action;
  final IconData icon;

  @override
  Widget build(BuildContext context) => DonationPanel(
    child: Column(
      children: [
        CircleAvatar(
          backgroundColor: AppColors.primary100,
          foregroundColor: AppColors.secondary600,
          child: Icon(icon),
        ),
        const SizedBox(height: 10),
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
    this.header,
  });
  final Future<T> Function() load;
  final List<Widget> Function(BuildContext, T) items;
  final Object? reloadSignal;
  final Widget? header;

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
          DonationPanel(
            child: Column(
              children: [
                CircularProgressIndicator(semanticsLabel: 'Memuat donasi'),
                SizedBox(height: 12),
                Text('Memuat data donasi…'),
              ],
            ),
          ),
        ];
      } else if (error != null) {
        children = [
          DonationNotice(
            error is DonationsException
                ? error.message
                : 'Gagal memuat data donasi.',
            icon: Icons.cloud_off_outlined,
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
            for (final child in [?widget.header, ...children])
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
  const CampaignImage(this.campaign, {super.key, this.aspectRatio = 2});
  final Campaign campaign;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    const fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary50,
            AppColors.primary200,
            AppColors.secondary200,
          ],
        ),
      ),
      child: Center(
        child: CircleAvatar(
          radius: 27,
          backgroundColor: AppColors.primary50,
          foregroundColor: AppColors.secondary600,
          child: Icon(Icons.eco_outlined, size: 28),
        ),
      ),
    );
    final url = campaign.imageUrl;
    return AspectRatio(
      aspectRatio: aspectRatio,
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
        Text(
          'Terkumpul ${rupiah(campaign.currentSen)}',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: AppColors.secondary800,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: [
            Text(
              'Target ${rupiah(campaign.targetSen)}',
              style: const TextStyle(color: AppColors.textMuted),
            ),
            Text(
              '${(progress * 100).toStringAsFixed(0)}%',
              style: const TextStyle(
                color: AppColors.secondary700,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: progress,
          minHeight: 8,
          color: AppColors.primary700,
          backgroundColor: AppColors.primary200,
          borderRadius: BorderRadius.circular(8),
          semanticsLabel: 'Progres kampanye',
        ),
        const SizedBox(height: 10),
        DonationLabel(
          campaign.acceptsDonations
              ? 'Menerima donasi'
              : 'Sedang tidak menerima donasi',
          icon: campaign.acceptsDonations
              ? Icons.eco_outlined
              : Icons.info_outline,
          foreground: campaign.acceptsDonations
              ? AppColors.secondary700
              : AppColors.neutral900,
          background: campaign.acceptsDonations
              ? AppColors.primary100
              : AppColors.neutral400,
        ),
      ],
    );
  }
}
