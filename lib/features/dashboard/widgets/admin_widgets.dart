import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_states.dart';
import '../../accounts/data/auth_api.dart';

const TextStyle adminTitle = TextStyle(
  fontSize: 15,
  fontWeight: FontWeight.w700,
  color: AppColors.secondary900,
);

const TextStyle adminMeta = TextStyle(
  fontSize: 12,
  height: 1.5,
  color: AppColors.neutral900,
);

/// A small rounded label with an icon, so colour is never the only clue.
class AdminPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color tint;

  const AdminPill(
    this.icon,
    this.label, {
    super.key,
    this.tint = AppColors.primary200,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: ShapeDecoration(color: tint, shape: const StadiumBorder()),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppColors.secondary900),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.secondary900,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Lays children out in equal columns that adapt to the width and font size.
class AdminGrid extends StatelessWidget {
  final List<Widget> children;

  /// The narrowest a column may be.
  final double minWidth;
  final int maxColumns;

  const AdminGrid({
    super.key,
    required this.children,
    required this.minWidth,
    this.maxColumns = 4,
  });

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 10.0;
        final columns =
            ((constraints.maxWidth + gap) / (minWidth * scale + gap))
                .floor()
                .clamp(1, maxColumns);
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}

/// A number with what it counts.
class AdminMetric extends StatelessWidget {
  final String value;
  final String label;
  final IconData? icon;

  const AdminMetric({
    super.key,
    required this.value,
    required this.label,
    this.icon,
  });

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 18, color: AppColors.secondary600),
          const SizedBox(height: 6),
        ],
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.secondary900,
          ),
        ),
        Text(label, style: adminMeta),
      ],
    ),
  );
}

/// Loads one thing and shows a skeleton or a retry meanwhile. [reload] keeps
/// what is on screen while it fetches again.
class AdminLoader<T> extends StatefulWidget {
  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data, Future<void> Function())
  builder;

  const AdminLoader({super.key, required this.load, required this.builder});

  @override
  State<AdminLoader<T>> createState() => _AdminLoaderState<T>();
}

class _AdminLoaderState<T> extends State<AdminLoader<T>> {
  T? _data;
  String? _error;

  @override
  void initState() {
    super.initState();
    // After the frame, as loading may end the session and change the page
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _error = null);
    try {
      final data = await widget.load();
      if (mounted) setState(() => _data = data);
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    if (data != null) return widget.builder(context, data, _load);
    if (_error != null) {
      return Center(
        child: SingleChildScrollView(
          child: AppMessageState(
            icon: LucideIcons.wifiOff,
            title: 'Belum kebuka nih',
            message: _error!,
            actionLabel: 'Coba lagi',
            onAction: _load,
          ),
        ),
      );
    }
    return const SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          AppSkeleton(height: 120),
          SizedBox(height: 12),
          AppSkeleton(height: 90),
          SizedBox(height: 12),
          AppSkeleton(height: 90),
        ],
      ),
    );
  }
}

/// A centred column that scrolls, for detail pages and forms.
class AdminPage extends StatelessWidget {
  final List<Widget> children;
  final ScrollController? controller;

  const AdminPage({super.key, required this.children, this.controller});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    controller: controller,
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}
