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
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/left_drawer.dart';
import '../../../core/widgets/motion.dart';
import '../../accounts/state/auth_scope.dart';
import '../models/ticket.dart';
import '../state/ticket_list_controller.dart';
import '../widgets/status_overview.dart';
import '../widgets/ticket_card.dart';
import '../widgets/ticket_detail_view.dart';

/// The help desk tab: counts, search and filters over the ticket list. Wide
/// screens open a ticket beside the list.
class HelpdeskScreen extends StatefulWidget {
  const HelpdeskScreen({super.key});

  @override
  State<HelpdeskScreen> createState() => _HelpdeskScreenState();
}

class _HelpdeskScreenState extends State<HelpdeskScreen> {
  TicketListController? _list;
  final _search = TextEditingController();
  final _scroll = ScrollController();
  Timer? _debounce;
  String? _loadedFor;
  String? _selected;
  bool _wide = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      // Fetch the next page before the end is reached
      if (_scroll.position.extentAfter < 300 && _list?.error == null) {
        _list?.loadMore();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = AuthScope.of(context);
    final id = auth.user?.id;
    if (id == null || id == _loadedFor) return;
    _loadedFor = id;
    _list?.dispose();
    final list = _list = TicketListController(auth);
    WidgetsBinding.instance.addPostFrameCallback((_) => list.load());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _scroll.dispose();
    _list?.dispose();
    super.dispose();
  }

  void _onSearch(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      final list = _list!;
      if (text.trim() != list.query.search) {
        list.apply(list.query.copyWith(search: text.trim()));
      }
    });
  }

  void _clearFilters() {
    _debounce?.cancel();
    _search.clear();
    _list!.apply(TicketQuery(sort: _list!.query.sort));
  }

  Future<void> _pickPriority() async {
    final list = _list!;
    final stats = list.stats;
    final picked = await showOptionSheet<String>(
      context,
      title: 'Prioritas',
      selected: list.query.priority?.api ?? '',
      options: [
        const SheetOption(value: '', label: 'Semua prioritas'),
        for (final priority in TicketPriority.values)
          SheetOption(
            value: priority.api,
            label: 'Prioritas ${priority.label.toLowerCase()}',
            subtitle: stats == null
                ? null
                : '${stats.priority(priority)} tiket',
          ),
      ],
    );
    if (picked == null || !mounted) return;
    await list.apply(
      list.query.copyWith(
        priority: () => picked.isEmpty ? null : TicketPriority.parse(picked),
      ),
    );
  }

  Future<void> _pickSort() async {
    final list = _list!;
    final picked = await showOptionSheet<TicketSort>(
      context,
      title: 'Urutkan',
      selected: list.query.sort,
      options: [
        for (final sort in TicketSort.values)
          SheetOption(value: sort, label: sort.label),
      ],
    );
    if (picked == null || !mounted) return;
    await list.apply(list.query.copyWith(sort: picked));
  }

  Future<void> _create() async {
    final id = await Navigator.pushNamed(context, AppRoutes.createTicket);
    if (id is! String || !mounted) return;
    unawaited(_list!.load());
    await _open(id);
  }

  Future<void> _open(String id) async {
    if (_wide) {
      setState(() => _selected = id);
      return;
    }
    await Navigator.pushNamed(context, AppRoutes.ticket, arguments: id);
    // The ticket may have been replied to or deleted
    if (mounted && AuthScope.of(context).isSignedIn) await _list!.load();
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthScope.of(context).user;
    const bottomNav = AppBottomNav(current: AppTab.help);

    if (user == null) {
      return Scaffold(
        appBar: _appBar(),
        drawer: const LeftDrawer(),
        bottomNavigationBar: bottomNav,
        body: _signedOut(),
      );
    }

    final list = _list!;
    return LayoutBuilder(
      builder: (context, constraints) {
        _wide = Breakpoints.isWide(constraints.maxWidth);
        if (!_wide && _selected != null) _carryOver(context);
        return Scaffold(
          drawer: const LeftDrawer(),
          bottomNavigationBar: bottomNav,
          appBar: _appBar(),
          body: ListenableBuilder(
            listenable: list,
            builder: (context, _) {
              final pane = Stack(
                children: [
                  _listPane(list, user.isAdmin),
                  Positioned(right: 16, bottom: 16, child: _createButton()),
                ],
              );
              if (!_wide) return pane;
              return Row(
                children: [
                  SizedBox(
                    key: const Key('ticket-list-pane'),
                    width: (constraints.maxWidth * 0.42).clamp(320, 440),
                    child: pane,
                  ),
                  const VerticalDivider(width: 1, color: AppColors.neutral400),
                  Expanded(
                    key: const Key('ticket-detail-pane'),
                    child: _detailPane(),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  /// The ticket that was beside the list becomes its own page.
  void _carryOver(BuildContext context) {
    // Not while something else, such as a picture, covers this page
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    final id = _selected!;
    _selected = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _open(id);
    });
  }

  AppBar _appBar() => AppBar(
    title: const Text('Bantuan'),
    backgroundColor: AppColors.secondary700,
  );

  Widget _createButton() => FloatingActionButton.extended(
    heroTag: 'create-ticket',
    backgroundColor: AppColors.secondary700,
    foregroundColor: AppColors.neutral50,
    onPressed: _create,
    icon: const Icon(LucideIcons.plus),
    label: const Text('Buat tiket'),
  );

  Widget _detailPane() {
    final id = _selected;
    if (id == null) {
      return const Center(
        child: SingleChildScrollView(
          child: AppMessageState(
            icon: LucideIcons.messagesSquare,
            title: 'Pilih tiket di sebelah kiri',
            message: 'Detail dan percakapannya muncul di sini.',
          ),
        ),
      );
    }
    return TicketDetailView(
      key: ValueKey(id),
      ticketId: id,
      embedded: true,
      onChanged: _list!.load,
      onDeleted: () {
        setState(() => _selected = null);
        _list!.load();
      },
    );
  }

  Widget _listPane(TicketListController list, bool admin) {
    return RefreshIndicator(
      color: AppColors.secondary600,
      onRefresh: list.load,
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverToBoxAdapter(child: _header(list)),
          PinnedHeaderSliver(child: _filterBar(list)),
          SliverPadding(
            // Room for the floating button under the last card
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
            sliver: _results(list, admin),
          ),
        ],
      ),
    );
  }

  Widget _header(TicketListController list) {
    return Stack(
      children: [
        const Positioned(
          left: 0,
          right: 0,
          top: 0,
          bottom: 56,
          child: AppBackdrop(),
        ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Ada yang bisa kami bantu?',
                    style: AppFonts.heading.copyWith(
                      fontSize: 22,
                      color: AppColors.neutral50,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _searchField(),
                  const SizedBox(height: 12),
                  StatusOverview(
                    stats: list.stats,
                    selected: list.query.status,
                    onSelected: (status) =>
                        list.apply(list.query.copyWith(status: () => status)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _searchField() => TextField(
    key: const Key('ticket-search'),
    controller: _search,
    onChanged: _onSearch,
    maxLength: 100,
    textInputAction: TextInputAction.search,
    decoration: InputDecoration(
      hintText: 'Cari judul atau deskripsi',
      counterText: '',
      filled: true,
      fillColor: AppColors.neutral50,
      prefixIcon: const Icon(LucideIcons.search, size: 20),
      suffixIcon: ValueListenableBuilder(
        valueListenable: _search,
        builder: (context, value, _) => value.text.isEmpty
            ? const SizedBox.shrink()
            : IconButton(
                tooltip: 'Hapus pencarian',
                icon: const Icon(LucideIcons.x, size: 18),
                onPressed: () {
                  _search.clear();
                  _onSearch('');
                },
              ),
      ),
      contentPadding: const EdgeInsets.symmetric(vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(99),
        borderSide: BorderSide.none,
      ),
    ),
  );

  Widget _filterBar(TicketListController list) {
    final query = list.query;
    Widget chip(
      String key,
      IconData icon,
      String label,
      bool active,
      VoidCallback onTap,
    ) => ActionChip(
      key: Key(key),
      avatar: Icon(
        icon,
        size: 16,
        color: active ? AppColors.neutral50 : AppColors.secondary700,
      ),
      label: Text(label),
      labelStyle: TextStyle(
        fontWeight: FontWeight.w600,
        color: active ? AppColors.neutral50 : AppColors.secondary800,
      ),
      backgroundColor: active ? AppColors.secondary700 : AppColors.neutral50,
      side: BorderSide(
        color: active ? AppColors.secondary700 : AppColors.neutral500,
      ),
      shape: const StadiumBorder(),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      onPressed: onTap,
    );

    return ColoredBox(
      color: AppColors.neutralSurface,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(
          spacing: 8,
          children: [
            chip(
              'priority-filter',
              LucideIcons.slidersHorizontal,
              query.priority?.label ?? 'Prioritas',
              query.priority != null,
              _pickPriority,
            ),
            chip(
              'sort-filter',
              LucideIcons.arrowUpDown,
              query.sort.label,
              query.sort != TicketSort.newest,
              _pickSort,
            ),
            if (list.loaded)
              Semantics(
                liveRegion: true,
                child: Text(
                  query.isFiltered
                      ? '${list.total} tiket cocok'
                      : '${list.total} tiket',
                  style: const TextStyle(color: AppColors.neutral900),
                ),
              ),
            if (query.isFiltered)
              TextButton(
                onPressed: _clearFilters,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.secondary600,
                ),
                child: const Text('Hapus filter'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _results(TicketListController list, bool admin) {
    Widget column(Widget child) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: child,
      ),
    );
    Widget single(Widget child) => SliverToBoxAdapter(child: column(child));

    if (!list.loaded) {
      if (list.error != null) {
        return single(
          AppMessageState(
            icon: LucideIcons.wifiOff,
            title: 'Tiketnya belum kebuka',
            message: list.error!,
            actionLabel: 'Coba lagi',
            onAction: list.load,
          ),
        );
      }
      return single(
        const Column(
          children: [
            AppSkeleton(height: 150),
            SizedBox(height: 10),
            AppSkeleton(height: 150),
          ],
        ),
      );
    }

    if (list.tickets.isEmpty) {
      return single(
        list.query.isFiltered
            ? const AppMessageState(
                icon: LucideIcons.searchX,
                title: 'Nggak ada yang cocok',
                message: 'Coba kata lain, atau hapus filternya.',
              )
            : AppMessageState(
                icon: LucideIcons.lifeBuoy,
                title: 'Belum ada tiket',
                message: 'Kalau ada yang ganjil, kabarin kami di sini.',
                actionLabel: 'Buat tiket pertama',
                onAction: _create,
              ),
      );
    }

    return SliverList.builder(
      itemCount: list.tickets.length + 1,
      itemBuilder: (context, index) {
        if (index == list.tickets.length) return column(_footer(list));
        final ticket = list.tickets[index];
        return KeyedSubtree(
          key: ValueKey(ticket.id),
          child: column(
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Reveal(
                offset: 16,
                delay: Duration(milliseconds: 40 * index.clamp(0, 6)),
                child: TicketCard(
                  ticket: ticket,
                  selected: _wide && ticket.id == _selected,
                  showRequester: admin,
                  onTap: () => _open(ticket.id),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// More to load, or a failed refresh of what is shown.
  Widget _footer(TicketListController list) {
    if (list.loadingMore) {
      return const AppSkeleton(height: 90);
    }
    return Column(
      children: [
        if (list.error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              list.error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.tertiary900),
            ),
          ),
        if (list.hasMore)
          AppButton(
            label: 'Muat lagi',
            variant: AppButtonVariant.outline,
            size: AppButtonSize.small,
            expand: false,
            onPressed: list.loadMore,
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
              icon: LucideIcons.lifeBuoy,
              title: 'Masuk dulu, yuk',
              message:
                  'Biar kamu bisa bikin tiket dan lihat balasan dari tim kami.',
              actionLabel: 'Masuk',
              onAction: () => Navigator.pushNamed(context, AppRoutes.login),
            ),
          ),
        ),
      ),
    );
  }
}
