import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/relative_time.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_segmented.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/feedback.dart';
import '../../accounts/data/auth_api.dart';
import '../../accounts/state/auth_scope.dart';
import '../data/admin_api.dart';
import '../models/admin_models.dart';
import '../widgets/admin_list.dart';
import '../widgets/admin_widgets.dart';

const AdminFilter _period = AdminFilter('period', 'Periode', {
  '': 'Semua waktu',
  'today': 'Hari ini',
  'week': '7 hari',
  'month': '30 hari',
});

/// Community posts and comments, for removing what breaks the rules.
class FeedsScreen extends StatefulWidget {
  const FeedsScreen({super.key});

  @override
  State<FeedsScreen> createState() => _FeedsScreenState();
}

class _FeedsScreenState extends State<FeedsScreen> {
  int _tab = 0;

  /// Asks for a reason, removes and reloads.
  Future<void> _remove(String path, String what, VoidCallback reload) async {
    final api = AdminApi(AuthScope.of(context));
    final messenger = ScaffoldMessenger.of(context);
    final reason = await showAppSheet<String>(
      context,
      title: 'Hapus $what ini?',
      builder: (_) => const _ReasonForm(),
    );
    if (reason == null) return;
    try {
      await api.call(
        'DELETE',
        path,
        body: {if (reason.isNotEmpty) 'reason': reason},
      );
      showToast(
        messenger,
        title: 'Dihapus',
        message: 'Penulisnya udah dikabari.',
      );
    } on AuthException catch (error) {
      if (error.isUnauthorized) return;
      showToast(
        messenger,
        type: ToastType.warning,
        title: 'Belum kehapus',
        message: error.message,
      );
    }
    reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Moderasi Feed'),
        backgroundColor: AppColors.secondary700,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: AppSegmented(
              labels: const ['Postingan', 'Komentar'],
              selected: _tab,
              onSelected: (tab) => setState(() => _tab = tab),
            ),
          ),
          Expanded(
            child: KeyedSubtree(
              key: ValueKey(_tab),
              child: _tab == 0 ? _posts() : _comments(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _posts() => AdminList<AdminPost>(
    path: 'feeds/posts/',
    read: AdminPost.fromJson,
    searchHint: 'Cari isi atau penulis',
    metrics: const [
      AdminMetricSpec('posts', 'Total postingan'),
      AdminMetricSpec('posts_week', 'Baru minggu ini'),
      AdminMetricSpec('comments', 'Total komentar'),
      AdminMetricSpec('likes', 'Total suka'),
    ],
    filters: const [
      _period,
      AdminFilter('sort', 'Urutkan', {
        'newest': 'Terbaru',
        'likes': 'Paling disukai',
        'comments': 'Paling ramai',
      }),
    ],
    item: (context, post, reload) => _card(
      author: post.author,
      createdAt: post.createdAt,
      content: post.content,
      meta: [
        '${post.likes} suka',
        '${post.comments} komentar',
        if (post.images > 0) '${post.images} gambar',
        ?post.challenge,
      ].join(' · '),
      tooltip: 'Hapus postingan',
      onRemove: () => _remove('feeds/posts/${post.id}/', 'postingan', reload),
    ),
  );

  Widget _comments() => AdminList<AdminComment>(
    path: 'feeds/comments/',
    read: AdminComment.fromJson,
    searchHint: 'Cari isi atau penulis',
    filters: const [_period],
    item: (context, comment, reload) => _card(
      author: comment.author,
      createdAt: comment.createdAt,
      content: comment.content,
      meta: 'Di postingan ${comment.postAuthor}: “${comment.postExcerpt}”',
      tooltip: 'Hapus komentar',
      onRemove: () =>
          _remove('feeds/comments/${comment.id}/', 'komentar', reload),
    ),
  );

  Widget _card({
    required String author,
    required DateTime? createdAt,
    required String content,
    required String meta,
    required String tooltip,
    required VoidCallback onRemove,
  }) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(author, style: adminTitle),
                  if (createdAt != null)
                    Text(relativeTime(createdAt), style: adminMeta),
                ],
              ),
            ),
            IconButton(
              tooltip: tooltip,
              onPressed: onRemove,
              color: AppColors.tertiary800,
              icon: const Icon(LucideIcons.trash2, size: 20),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          content,
          style: const TextStyle(height: 1.5, color: AppColors.secondary900),
        ),
        const SizedBox(height: 6),
        Text(meta, style: adminMeta),
      ],
    ),
  );
}

class _ReasonForm extends StatefulWidget {
  const _ReasonForm();

  @override
  State<_ReasonForm> createState() => _ReasonFormState();
}

class _ReasonFormState extends State<_ReasonForm> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    // Stays above the keyboard
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Nggak bisa dibalikin. Alasanmu dikirim ke penulisnya.',
          style: TextStyle(height: 1.5, color: AppColors.neutral900),
        ),
        const SizedBox(height: 14),
        AppTextField(
          key: const Key('remove-reason'),
          controller: _reason,
          label: 'Alasan (opsional)',
          icon: LucideIcons.messageSquare,
          maxLength: 200,
          maxLines: 3,
          showCounter: false,
          textInputAction: TextInputAction.done,
          textCapitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: 14),
        AppButton(
          label: 'Hapus sekarang',
          variant: AppButtonVariant.danger,
          onPressed: () => Navigator.pop(context, _reason.text.trim()),
        ),
        const SizedBox(height: 10),
        AppButton(
          label: 'Nggak jadi',
          variant: AppButtonVariant.outline,
          onPressed: () => Navigator.pop(context),
        ),
      ],
    ),
  );
}
