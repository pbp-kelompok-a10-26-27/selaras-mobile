import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../core/theme/app_fonts.dart';
import '../../accounts/state/auth_scope.dart';
import '../data/challenges_api.dart';
import '../models/challenge.dart';
import '../state/challenges_controller.dart';
import '../widgets/challenge_card.dart';
import '../widgets/challenge_feedback.dart';
import '../widgets/community_goals_section.dart';
import '../widgets/weather_advice_card.dart';
import 'challenge_detail_screen.dart';
import 'challenge_history_screen.dart';
import '../../../core/widgets/app_states.dart';

/// Green Challenges catalog screen with weather advice, community goals,
/// keyword search, and status filters.
class ChallengesScreen extends StatefulWidget {
  final ChallengesApi? api;
  final void Function(Challenge challenge)? onOpenChallenge;
  final VoidCallback? onOpenHistory;

  const ChallengesScreen({
    super.key,
    this.api,
    this.onOpenChallenge,
    this.onOpenHistory,
  });

  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen> {
  late final ChallengesController _controller;
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _controller = ChallengesController(
      api: widget.api,
      onUnauthorized: _handleUnauthorized,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = AuthScope.maybeOf(context);
    unawaited(
      _controller.syncAuth(
        token: auth?.token,
        isSignedIn: auth?.isSignedIn ?? false,
      ),
    );
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _handleUnauthorized() {
    if (!mounted) return;
    final auth = AuthScope.maybeOf(context);
    if (auth != null && auth.isSignedIn) {
      unawaited(auth.expire());
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      unawaited(_controller.setSearchQuery(value));
    });
    setState(() {});
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {});
    unawaited(_controller.setSearchQuery(''));
  }

  void _clearAllFilters() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {});
    unawaited(_controller.clearFilters());
  }

  void _openChallenge(Challenge challenge) {
    if (widget.onOpenChallenge != null) {
      widget.onOpenChallenge!(challenge);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChallengeDetailScreen(
          slug: challenge.slug,
          initialChallenge: challenge,
          api: widget.api,
          onMutated: () => unawaited(_controller.refresh()),
        ),
      ),
    );
  }

  void _openHistory() {
    if (!_controller.isSignedIn) {
      Navigator.of(context).pushNamed(AppRoutes.login);
      return;
    }
    if (widget.onOpenHistory != null) {
      widget.onOpenHistory!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChallengeHistoryScreen(
          api: widget.api,
          onMutated: () => unawaited(_controller.refresh()),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Challenge'),
        actions: [
          IconButton(
            key: const Key('challenges-history-action'),
            tooltip: 'Challenge saya',
            icon: const Icon(LucideIcons.history),
            onPressed: _openHistory,
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          return RefreshIndicator(
            color: AppColors.secondary600,
            onRefresh: _controller.refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Header(
                          isSignedIn: _controller.isSignedIn,
                          onOpenHistory: _openHistory,
                        ),
                        if (_controller.weather != null) ...[
                          const SizedBox(height: 18),
                          WeatherAdviceCard(
                            weather: _controller.weather!,
                            selectedLocation: _controller.selectedLocation,
                            loading: _controller.isWeatherLoading,
                            onSelectLocation: (preset) =>
                                unawaited(_controller.selectLocation(preset)),
                          ),
                        ],
                        if (_controller.communityGoals.isNotEmpty) ...[
                          const SizedBox(height: 22),
                          CommunityGoalsSection(
                            goals: _controller.communityGoals,
                          ),
                        ],
                        const SizedBox(height: 22),
                        _FilterControls(
                          searchController: _searchController,
                          filters: _controller.availableFilters,
                          activeFilter: _controller.statusFilter,
                          hasActiveFilters: _controller.hasActiveFilters,
                          resultCount: _controller.challenges.length,
                          isFiltering: _controller.isFiltering,
                          onSearchChanged: _onSearchChanged,
                          onSearchSubmitted: (value) {
                            _searchDebounce?.cancel();
                            unawaited(_controller.setSearchQuery(value));
                          },
                          onClearSearch: _clearSearch,
                          onSelectFilter: (filter) =>
                              unawaited(_controller.setStatusFilter(filter)),
                          onClearAllFilters: _clearAllFilters,
                        ),
                        const SizedBox(height: 14),
                        _CatalogBody(
                          controller: _controller,
                          onRetry: () => unawaited(_controller.loadAll()),
                          onClearFilters: _clearAllFilters,
                          onOpenChallenge: _openChallenge,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final bool isSignedIn;
  final VoidCallback onOpenHistory;

  const _Header({required this.isSignedIn, required this.onOpenHistory});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The button drops below the heading on narrow screens
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Text(
                'Challenge hijau',
                style: AppFonts.heading.copyWith(
                  fontSize: 28,
                  color: AppColors.foreground,
                ),
              ),
              if (isSignedIn)
                OutlinedButton.icon(
                  key: const Key('challenges-history-chip'),
                  onPressed: onOpenHistory,
                  icon: const Icon(LucideIcons.award, size: 15),
                  label: const Text('Challenge saya'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.secondary800,
                    backgroundColor: AppColors.neutral50,
                    side: const BorderSide(color: AppColors.neutral400),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    textStyle: const TextStyle(
                      fontFamily: AppFonts.sans,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Bangun kebiasaan ramah lingkungan lewat challenge harian dan '
          'mingguan. Kumpulkan lencana dan lihat dampak yang kamu buat.',
          style: TextStyle(
            fontSize: 13.5,
            height: 1.5,
            color: AppColors.neutral900,
          ),
        ),
      ],
    );
  }
}

class _FilterControls extends StatelessWidget {
  final TextEditingController searchController;
  final List<ChallengeStatusFilter> filters;
  final ChallengeStatusFilter activeFilter;
  final bool hasActiveFilters;
  final int resultCount;
  final bool isFiltering;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onSearchSubmitted;
  final VoidCallback onClearSearch;
  final ValueChanged<ChallengeStatusFilter> onSelectFilter;
  final VoidCallback onClearAllFilters;

  const _FilterControls({
    required this.searchController,
    required this.filters,
    required this.activeFilter,
    required this.hasActiveFilters,
    required this.resultCount,
    required this.isFiltering,
    required this.onSearchChanged,
    required this.onSearchSubmitted,
    required this.onClearSearch,
    required this.onSelectFilter,
    required this.onClearAllFilters,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('challenges-search-field'),
          controller: searchController,
          textInputAction: TextInputAction.search,
          onChanged: onSearchChanged,
          onSubmitted: onSearchSubmitted,
          decoration: InputDecoration(
            hintText: 'Cari judul atau topik challenge...',
            hintStyle: const TextStyle(
              fontSize: 13.5,
              color: AppColors.neutral700,
            ),
            prefixIcon: const Icon(
              LucideIcons.search,
              size: 18,
              color: AppColors.secondary600,
            ),
            suffixIcon: searchController.text.isNotEmpty
                ? IconButton(
                    key: const Key('challenges-search-clear'),
                    tooltip: 'Hapus pencarian',
                    icon: const Icon(LucideIcons.x, size: 16),
                    onPressed: onClearSearch,
                  )
                : null,
            filled: true,
            fillColor: AppColors.neutral50,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.neutral400),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.neutral400),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: AppColors.primary500,
                width: 1.5,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < filters.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                ChoiceChip(
                  key: Key('challenges-filter-${filters[i].apiValue}'),
                  label: Text(filters[i].label),
                  selected: activeFilter == filters[i],
                  onSelected: (_) => onSelectFilter(filters[i]),
                  selectedColor: AppColors.secondary700,
                  backgroundColor: AppColors.neutral50,
                  side: BorderSide(
                    color: activeFilter == filters[i]
                        ? AppColors.secondary700
                        : AppColors.neutral400,
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: activeFilter == filters[i]
                        ? AppColors.neutral50
                        : AppColors.secondary900,
                  ),
                  showCheckmark: false,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Text(
              '$resultCount challenge',
              key: const Key('challenges-result-count'),
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.neutral800,
              ),
            ),
            if (isFiltering) ...[
              const SizedBox(width: 8),
              const SizedBox.square(
                dimension: 13,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.secondary600,
                ),
              ),
            ],
            const Spacer(),
            if (hasActiveFilters)
              TextButton.icon(
                key: const Key('challenges-reset-filters'),
                onPressed: onClearAllFilters,
                icon: const Icon(LucideIcons.rotateCcw, size: 14),
                label: const Text('Reset filter'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.secondary700,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: const TextStyle(
                    fontFamily: AppFonts.sans,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _CatalogBody extends StatelessWidget {
  final ChallengesController controller;
  final VoidCallback onRetry;
  final VoidCallback onClearFilters;
  final void Function(Challenge challenge) onOpenChallenge;

  const _CatalogBody({
    required this.controller,
    required this.onRetry,
    required this.onClearFilters,
    required this.onOpenChallenge,
  });

  @override
  Widget build(BuildContext context) {
    if (controller.isLoading && controller.challenges.isEmpty) {
      return const AppListSkeleton(
        height: 170,
        semanticsLabel: 'Memuat challenge',
      );
    }

    if (controller.errorMessage != null && controller.challenges.isEmpty) {
      return ChallengeStateCard(
        icon: LucideIcons.wifiOff,
        title: 'Gagal memuat challenge',
        message: controller.errorMessage!,
        actionLabel: 'Coba lagi',
        actionIcon: LucideIcons.refreshCw,
        onAction: onRetry,
        isError: true,
      );
    }

    if (controller.challenges.isEmpty) {
      final filtered = controller.hasActiveFilters;
      return ChallengeStateCard(
        icon: LucideIcons.compass,
        title: filtered
            ? 'Challenge tidak ditemukan'
            : 'Belum ada challenge tersedia',
        message: filtered
            ? 'Coba ubah kata kunci pencarian atau pilih status lain.'
            : 'Nantikan tantangan hidup berkelanjutan terbaru dari SELARAS.',
        actionLabel: filtered ? 'Reset filter' : 'Muat ulang',
        actionIcon: filtered ? LucideIcons.rotateCcw : LucideIcons.refreshCw,
        onAction: filtered ? onClearFilters : onRetry,
      );
    }

    return AnimatedOpacity(
      opacity: controller.isFiltering ? 0.65 : 1,
      duration: const Duration(milliseconds: 160),
      child: Column(
        children: [
          if (controller.errorMessage != null) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.tertiary200,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.tertiary300),
              ),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.circleAlert,
                    size: 16,
                    color: AppColors.tertiary900,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      controller.errorMessage!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.tertiary900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          for (var i = 0; i < controller.challenges.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            ChallengeCard(
              challenge: controller.challenges[i],
              onTap: () => onOpenChallenge(controller.challenges[i]),
            ),
          ],
        ],
      ),
    );
  }
}
