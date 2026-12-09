/// Articles and donation campaigns. Articles can be reviewed in the app;
/// verifying donations stays on the website, which is where the API leaves it.
library;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/rupiah.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_progress_bar.dart';
import '../../../core/widgets/feedback.dart';
import '../models/admin_models.dart';
import '../widgets/admin_list.dart';
import '../widgets/admin_widgets.dart';
import '../../../core/widgets/app_button.dart';
import '../../accounts/state/auth_scope.dart';
import '../../articles/data/article_api.dart';
import '../../articles/screens/article_review_screen.dart';
import '../../articles/state/reader_progress.dart';

class ArticlesScreen extends StatefulWidget {
  /// Preselects a status, e.g. `PENDING`.
  final String status;

  const ArticlesScreen({super.key, this.status = ''});

  @override
  State<ArticlesScreen> createState() => _ArticlesScreenState();
}

class _ArticlesScreenState extends State<ArticlesScreen> {
  /// Bumped after reviewing, so the list reloads.
  int _revision = 0;

  Future<void> _review() async {
    const api = ArticleApi();
    final progress = ReaderProgress(api, AuthScope.of(context));
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ArticleReviewScreen(api: api, progress: progress, onChanged: () {}),
      ),
    );
    progress.dispose();
    if (mounted) setState(() => _revision++);
  }

  Widget _list() => AdminList<AdminArticle>(
    key: ValueKey(_revision),
    path: 'articles/',
    read: AdminArticle.fromJson,
    initialQuery: {if (widget.status.isNotEmpty) 'status': widget.status},
    searchHint: 'Cari judul atau penulis',
    metrics: const [
      AdminMetricSpec('total', 'Total artikel'),
      AdminMetricSpec('published', 'Terbit'),
      AdminMetricSpec('pending', 'Antre direview'),
      AdminMetricSpec('drafts', 'Masih draf'),
    ],
    filters: [
      AdminFilter.any('status', 'Status', const {
        'PENDING': 'Menunggu',
        'PUBLISHED': 'Terbit',
        'REJECTED': 'Ditolak',
        'DRAFT': 'Draf',
      }),
    ],
    item: (context, article, _) => AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPill(
            switch (article.status) {
              'PUBLISHED' => LucideIcons.circleCheck,
              'PENDING' => LucideIcons.clock,
              'REJECTED' => LucideIcons.circleX,
              _ => LucideIcons.pencil,
            },
            article.statusLabel,
            tint: switch (article.status) {
              'PUBLISHED' => AppColors.primary200,
              'PENDING' => AppColors.tertiary200,
              'REJECTED' => AppColors.tertiary300,
              _ => AppColors.neutral400,
            },
          ),
          const SizedBox(height: 8),
          Text(article.title, style: adminTitle),
          Text(
            '${article.author} · ${article.category} · '
            '${article.reads} dibaca',
            style: adminMeta,
          ),
          if (article.summary.isNotEmpty)
            Text(
              article.summary,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: adminMeta,
            ),
          if (article.reviewNote.isNotEmpty)
            Text('Catatan: ${article.reviewNote}', style: adminMeta),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Artikel')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: AppButton(
              label: 'Review artikel',
              iconLeft: LucideIcons.clipboardCheck,
              size: AppButtonSize.small,
              onPressed: _review,
            ),
          ),
          Expanded(child: _list()),
        ],
      ),
    );
  }
}

class DonationsScreen extends StatelessWidget {
  const DonationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Donasi')),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: FormBanner(
              message: 'Verifikasi bukti donasi dilakukan lewat website.',
              tone: BannerTone.info,
            ),
          ),
          Expanded(
            child: AdminList<AdminCampaign>(
              path: 'donations/campaigns/',
              read: AdminCampaign.fromJson,
              searchHint: 'Cari kampanye',
              metrics: const [
                AdminMetricSpec('collected', 'Terkumpul', isMoney: true),
                AdminMetricSpec(
                  'pending_amount',
                  'Belum diverifikasi',
                  isMoney: true,
                ),
                AdminMetricSpec('donors', 'Donatur'),
                AdminMetricSpec('open_campaigns', 'Kampanye dibuka'),
              ],
              filters: [
                AdminFilter.any('status', 'Status', const {
                  'PUBLISHED': 'Tayang',
                  'DRAFT': 'Draf',
                  'CLOSED': 'Ditutup',
                }),
              ],
              item: (context, campaign, _) => AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        AdminPill(LucideIcons.flag, campaign.statusLabel),
                        if (campaign.pending > 0)
                          AdminPill(
                            LucideIcons.hourglass,
                            '${campaign.pending} donasi menunggu',
                            tint: AppColors.tertiary200,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(campaign.title, style: adminTitle),
                    const SizedBox(height: 8),
                    AppProgressBar(
                      value: campaign.percent / 100,
                      label: 'Terkumpul untuk ${campaign.title}',
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${rupiah(campaign.collected)} dari '
                      '${rupiah(campaign.target)}',
                      style: adminMeta,
                    ),
                    Text('${campaign.donors} donatur', style: adminMeta),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
