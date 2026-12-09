import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/rupiah.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_states.dart';
import '../../accounts/state/auth_scope.dart';
import '../data/admin_api.dart';
import '../state/admin_list_controller.dart';
import 'admin_widgets.dart';

/// A filter chosen from a bottom sheet.
class AdminFilter {
  final String key;
  final String label;

  /// API value to label. An empty value means "no filter".
  final Map<String, String> options;

  const AdminFilter(this.key, this.label, this.options);

  /// With "Semua" first.
  AdminFilter.any(this.key, this.label, Map<String, String> choices)
    : options = {'': 'Semua', ...choices};
}

class AdminMetricSpec {
  final String key;
  final String label;
  final bool isMoney;

  const AdminMetricSpec(this.key, this.label, {this.isMoney = false});
}

/// Numbers, search, filters and cards of one admin list.
class AdminList<T> extends StatefulWidget {
  final String path;
  final T Function(Json json) read;
  final Widget Function(BuildContext context, T item, VoidCallback reload) item;
  final List<AdminFilter> filters;
  final List<AdminMetricSpec> metrics;
  final String? statsPath;

  /// `null` leaves out the search box.
  final String? searchHint;
  final Map<String, String> initialQuery;

  const AdminList({
    super.key,
    required this.path,
    required this.read,
    required this.item,
    this.filters = const [],
    this.metrics = const [],
    this.statsPath,
    this.searchHint,
    this.initialQuery = const {},
  });

  @override
  State<AdminList<T>> createState() => AdminListState<T>();
}

class AdminListState<T> extends State<AdminList<T>> {
  AdminListController<T>? _controller;
  final _search = TextEditingController();
  Timer? _debounce;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    final controller = _controller = AdminListController<T>(
      AdminApi(AuthScope.of(context)),
      widget.path,
      widget.read,
      statsPath: widget.statsPath,
      query: widget.initialQuery,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) controller.load();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _controller?.dispose();
    super.dispose();
  }

  void reload() {
    if (mounted) _controller!.load();
  }

  void _searchNow(String text) {
    _debounce?.cancel();
    _controller!.setFilter('search', text.trim());
  }

  void _searchSoon(String text) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 400),
      () => _searchNow(text),
    );
  }

  Future<void> _choose(AdminFilter filter) async {
    final choice = await showOptionSheet<String>(
      context,
      title: filter.label,
      selected: _selected(filter),
      options: [
        for (final option in filter.options.entries)
          SheetOption(
            value: option.key,
            label: option.value,
            icon: option.key == _selected(filter)
                ? LucideIcons.circleCheck
                : LucideIcons.circle,
          ),
      ],
    );
    if (choice != null && mounted) {
      await _controller!.setFilter(filter.key, choice);
    }
  }

  String _selected(AdminFilter filter) {
    final value = _controller!.filter(filter.key);
    return filter.options.containsKey(value)
        ? value
        : filter.options.keys.first;
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller!;

    return RefreshIndicator(
      color: AppColors.secondary600,
      onRefresh: controller.load,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          // Room for the floating button
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  if (controller.metrics.isNotEmpty) _numbers(controller),
                  if (widget.searchHint != null) _searchBox(),
                  if (widget.filters.isNotEmpty) _chips(),
                  ..._results(controller),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _numbers(AdminListController<T> controller) => AdminGrid(
    minWidth: 130,
    children: [
      for (final metric in widget.metrics)
        AdminMetric(
          label: metric.label,
          value: metric.isMoney
              ? rupiah(controller.metrics[metric.key])
              : '${controller.metrics[metric.key] ?? 0}',
        ),
    ],
  );

  Widget _searchBox() => TextField(
    key: const Key('admin-search'),
    controller: _search,
    textInputAction: TextInputAction.search,
    onChanged: _searchSoon,
    onSubmitted: _searchNow,
    decoration: InputDecoration(
      hintText: widget.searchHint,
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
                  _searchNow('');
                },
              ),
      ),
      filled: true,
      fillColor: AppColors.neutral50,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(99)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(99),
        borderSide: const BorderSide(color: AppColors.neutral400),
      ),
    ),
  );

  Widget _chips() => Wrap(
    spacing: 8,
    children: [
      for (final filter in widget.filters)
        ActionChip(
          label: Text('${filter.label}: ${filter.options[_selected(filter)]}'),
          avatar: const Icon(LucideIcons.chevronDown, size: 16),
          materialTapTargetSize: MaterialTapTargetSize.padded,
          backgroundColor: AppColors.neutral50,
          shape: const StadiumBorder(),
          side: const BorderSide(color: AppColors.neutral500),
          onPressed: () => _choose(filter),
        ),
    ],
  );

  List<Widget> _results(AdminListController<T> controller) {
    final items = controller.items;
    if (items.isEmpty) {
      if (controller.loading) {
        return const [
          AppSkeleton(height: 110),
          AppSkeleton(height: 110),
          AppSkeleton(height: 110),
        ];
      }
      if (controller.error != null) {
        return [
          AppMessageState(
            icon: LucideIcons.wifiOff,
            title: 'Daftarnya belum kebuka',
            message: controller.error!,
            actionLabel: 'Coba lagi',
            onAction: controller.load,
          ),
        ];
      }
      return const [
        AppMessageState(
          icon: LucideIcons.inbox,
          title: 'Kosong nih',
          message: 'Belum ada yang cocok. Coba ubah filternya.',
        ),
      ];
    }

    return [
      if (controller.error != null)
        Text(controller.error!, style: adminMeta, textAlign: TextAlign.center),
      Text('${controller.count} data', style: adminMeta),
      AdminGrid(
        minWidth: 340,
        maxColumns: 2,
        children: [
          for (final item in items) widget.item(context, item, reload),
        ],
      ),
      if (controller.hasMore)
        AppButton(
          label: 'Muat lebih banyak',
          variant: AppButtonVariant.outline,
          loading: controller.loadingMore,
          onPressed: controller.loadMore,
        ),
    ];
  }
}
