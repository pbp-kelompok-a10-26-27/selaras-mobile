import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/breakpoints.dart';
import '../../../core/widgets/app_backdrop.dart';
import '../../../core/widgets/app_bottom_nav.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_segmented.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/left_drawer.dart';
import '../../../core/widgets/motion.dart';
import '../../accounts/state/auth_scope.dart';
import '../models/app_notification.dart';
import '../state/inbox_controller.dart';
import '../state/unread_scope.dart';
import '../utils/day_group.dart';
import '../utils/notification_target.dart';
import '../widgets/notification_detail.dart';
import '../widgets/notification_tile.dart';

/// The notification tab. Wide screens read a notification beside the list.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  InboxController? _inbox;
  final _scroll = ScrollController();
  String? _loadedFor;
  String? _selected;
  bool _wide = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      // Fetch the next page before the end is reached
      if (_scroll.position.extentAfter < 300 && _inbox?.error == null) {
        _inbox?.loadMore();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = AuthScope.of(context);
    final unread = UnreadScope.maybeOf(context)!;
    final id = auth.user?.id;
    if (id == null || id == _loadedFor) return;
    _loadedFor = id;
    _inbox?.dispose();
    final inbox = _inbox = InboxController(auth, unread);
    WidgetsBinding.instance.addPostFrameCallback((_) => inbox.load());
  }

  @override
  void dispose() {
    _scroll.dispose();
    _inbox?.dispose();
    super.dispose();
  }

  void _report(ScaffoldMessengerState messenger, String? error) {
    if (error == null) return;
    showToast(
      messenger,
      title: 'Belum kesimpan',
      message: error,
      type: ToastType.warning,
    );
  }

  Future<void> _markRead(AppNotification item) async {
    final messenger = ScaffoldMessenger.of(context);
    _report(messenger, await _inbox!.markRead(item));
  }

  Future<void> _markAll() async {
    final sure = await showConfirmSheet(
      context,
      title: 'Tandai semua dibaca?',
      message: 'Yang udah ditandai nggak bisa dibalikin jadi belum dibaca.',
      confirmLabel: 'Ya, tandai',
    );
    if (!sure || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final error = await _inbox!.markAll();
    if (error != null) return _report(messenger, error);
    showToast(
      messenger,
      title: 'Beres',
      message: 'Semua notifikasi udah ditandai dibaca.',
    );
  }

  Future<void> _open(AppNotification item) async {
    unawaited(_markRead(item));
    if (_wide) {
      setState(() => _selected = item.id);
      return;
    }
    final target = await showAppSheet<NotificationTarget>(
      context,
      title: item.kindLabel,
      builder: (sheet) => NotificationDetail(
        notification: item,
        onOpen: (target) => Navigator.pop(sheet, target),
      ),
    );
    if (target != null && mounted) _goTo(target);
  }

  void _goTo(NotificationTarget target) =>
      Navigator.pushNamed(context, target.route);

  Future<void> _showNew() async {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    await _inbox!.load();
  }

  @override
  Widget build(BuildContext context) {
    const bottomNav = AppBottomNav(current: AppTab.notifications);
    final appBar = AppBar(
      title: const Text('Notifikasi'),
      backgroundColor: AppColors.secondary700,
    );

    if (AuthScope.of(context).user == null) {
      return Scaffold(
        appBar: appBar,
        drawer: const LeftDrawer(),
        bottomNavigationBar: bottomNav,
        body: _signedOut(),
      );
    }

    final inbox = _inbox!;
    return LayoutBuilder(
      builder: (context, constraints) {
        _wide = Breakpoints.isWide(constraints.maxWidth);
        return Scaffold(
          appBar: appBar,
          drawer: const LeftDrawer(),
          bottomNavigationBar: bottomNav,
          body: ListenableBuilder(
            listenable: inbox,
            builder: (context, _) {
              final list = _list(inbox);
              if (!_wide) return list;
              return Row(
                children: [
                  SizedBox(
                    key: const Key('inbox-list-pane'),
                    width: (constraints.maxWidth * 0.44).clamp(320, 460),
                    child: list,
                  ),
                  const VerticalDivider(width: 1, color: AppColors.neutral400),
                  Expanded(
                    key: const Key('inbox-detail-pane'),
                    child: _detailPane(inbox),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _newPill() => FilledButton.icon(
    onPressed: _showNew,
    style: FilledButton.styleFrom(
      backgroundColor: AppColors.secondary900,
      foregroundColor: AppColors.neutral50,
      minimumSize: const Size(48, 44),
    ),
    icon: const Icon(LucideIcons.arrowUp, size: 18),
    label: const Text('Ada notifikasi baru'),
  );

  Widget _detailPane(InboxController inbox) {
    final item = inbox.items.where((item) => item.id == _selected).firstOrNull;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: item == null
            ? const AppMessageState(
                icon: LucideIcons.bellRing,
                title: 'Pilih notifikasi di sebelah kiri',
                message: 'Isi lengkapnya muncul di sini.',
              )
            : ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: AppCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Text(
                        item.kindLabel,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.secondary600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      NotificationDetail(notification: item, onOpen: _goTo),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _list(InboxController inbox) {
    return RefreshIndicator(
      color: AppColors.secondary600,
      onRefresh: inbox.load,
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: _header(inbox)),
          PinnedHeaderSliver(child: _filterBar(inbox)),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            sliver: _results(inbox),
          ),
        ],
      ),
    );
  }

  /// Stays in reach while scrolling, with the offer to show new arrivals.
  Widget _filterBar(InboxController inbox) => ColoredBox(
    color: AppColors.neutralSurface,
    child: _column(
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
        child: Column(
          children: [
            AppSegmented(
              labels: const ['Semua', 'Belum dibaca'],
              selected: inbox.filter.index,
              onSelected: (index) {
                setState(() => _selected = null);
                inbox.setFilter(NotificationFilter.values[index]);
              },
            ),
            SmoothSize(
              child: !inbox.hasNew
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: _newPill(),
                    ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _column(Widget child) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: child,
    ),
  );

  Widget _header(InboxController inbox) {
    final count = inbox.unread.count;
    final headline = !inbox.loaded
        ? 'Kabar buat kamu'
        : count == 0
        ? 'Semua udah kebaca'
        : '$count belum dibaca';

    return Stack(
      children: [
        const Positioned.fill(child: AppBackdrop()),
        _column(
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Text(
                    headline,
                    style: AppFonts.heading.copyWith(
                      fontSize: 24,
                      color: AppColors.neutral50,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  inbox.loaded && count == 0
                      ? 'Mantap, nggak ada yang ketinggalan.'
                      : 'Geser ke kiri buat tandai dibaca.',
                  style: const TextStyle(color: AppColors.primary200),
                ),
                SmoothSize(
                  child: !inbox.loaded || count == 0
                      ? const SizedBox(width: double.infinity)
                      : Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: FilledButton.icon(
                              onPressed: _markAll,
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary200,
                                foregroundColor: AppColors.secondary900,
                                minimumSize: const Size(48, 44),
                              ),
                              icon: const Icon(
                                LucideIcons.checkCheck,
                                size: 18,
                              ),
                              label: const Text('Tandai semua dibaca'),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _results(InboxController inbox) {
    Widget single(Widget child) => SliverToBoxAdapter(child: _column(child));

    if (!inbox.loaded) {
      if (inbox.error != null) {
        return single(
          AppMessageState(
            icon: LucideIcons.wifiOff,
            title: 'Notifikasinya belum kebuka',
            message: inbox.error!,
            actionLabel: 'Coba lagi',
            onAction: inbox.load,
          ),
        );
      }
      return single(
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Column(
            children: [
              AppSkeleton(height: 88),
              SizedBox(height: 8),
              AppSkeleton(height: 88),
              SizedBox(height: 8),
              AppSkeleton(height: 88),
            ],
          ),
        ),
      );
    }

    // In the unread view, what was just read stays until the next refresh so
    // the list does not jump under the finger
    final items = inbox.items;
    final nothingUnread =
        inbox.filter == NotificationFilter.unread && inbox.unread.count == 0;

    if (items.isEmpty || nothingUnread) {
      return single(
        inbox.filter == NotificationFilter.unread
            ? const AppMessageState(
                icon: LucideIcons.checkCheck,
                title: 'Udah kebaca semua',
                message: 'Nggak ada yang ketinggalan. Santai dulu.',
              )
            : const AppMessageState(
                icon: LucideIcons.bell,
                title: 'Belum ada notifikasi',
                message:
                    'Suka, komentar, dan lencana baru bakal muncul di sini.',
              ),
      );
    }

    // Headings and rows in one list
    final entries = <Object>[];
    String? group;
    for (final item in items) {
      final next = dayGroup(item.createdAt);
      if (next != group) entries.add(group = next);
      entries.add(item);
    }

    return SliverList.builder(
      itemCount: entries.length + 1,
      itemBuilder: (context, index) {
        if (index == entries.length) return _column(_footer(inbox));
        final entry = entries[index];
        if (entry is String) {
          return _column(
            Container(
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
              child: Semantics(
                header: true,
                child: Text(
                  entry,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary800,
                  ),
                ),
              ),
            ),
          );
        }
        final item = entry as AppNotification;
        return KeyedSubtree(
          key: ValueKey(item.id),
          child: _column(
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Reveal(
                offset: 16,
                delay: Duration(milliseconds: 40 * index.clamp(0, 6)),
                child: NotificationTile(
                  key: Key('notification-${item.id}'),
                  notification: item,
                  selected: _wide && item.id == _selected,
                  onOpen: () => _open(item),
                  onMarkRead: () => _markRead(item),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// More to load, or a failed refresh of what is shown.
  Widget _footer(InboxController inbox) {
    if (inbox.loadingMore) return const AppSkeleton(height: 88);
    return Column(
      children: [
        if (inbox.error != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              inbox.error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.tertiary900),
            ),
          ),
        if (inbox.hasMore)
          AppButton(
            label: 'Muat lagi',
            variant: AppButtonVariant.outline,
            size: AppButtonSize.small,
            expand: false,
            onPressed: inbox.loadMore,
          ),
      ],
    );
  }

  Widget _signedOut() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: AppCard(
            padding: const EdgeInsets.all(8),
            child: AppMessageState(
              icon: LucideIcons.bell,
              title: 'Masuk dulu, yuk',
              message: 'Biar kabar soal aktivitas kamu muncul di sini.',
              actionLabel: 'Masuk',
              onAction: () => Navigator.pushNamed(context, AppRoutes.login),
            ),
          ),
        ),
      ),
    );
  }
}
