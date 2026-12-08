import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../models/weather_advice.dart';
import '../state/challenges_controller.dart';
import '../utils/challenge_formatters.dart';

/// Weather-based activity suggestion card powered by Open-Meteo via backend.
class WeatherAdviceCard extends StatelessWidget {
  final WeatherAdvice weather;
  final WeatherLocationPreset? selectedLocation;
  final bool loading;
  final ValueChanged<WeatherLocationPreset?> onSelectLocation;

  const WeatherAdviceCard({
    super.key,
    required this.weather,
    required this.selectedLocation,
    required this.onSelectLocation,
    this.loading = false,
  });

  Future<void> _pickLocation(BuildContext context) async {
    final chosen = await showModalBottomSheet<WeatherLocationPreset>(
      context: context,
      backgroundColor: AppColors.neutral50,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _LocationPickerSheet(
        selected: selectedLocation ?? WeatherLocationPreset.presets.first,
      ),
    );
    if (chosen != null) {
      onSelectLocation(chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOutdoor = weather.isOutdoorFriendly;
    final badgeBg = isOutdoor ? AppColors.primary100 : AppColors.secondary100;
    final badgeBorder = isOutdoor
        ? AppColors.primary300
        : AppColors.secondary200;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.neutral50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.neutral400),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: badgeBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      ChallengeFormatters.lucideIcon(weather.icon),
                      size: 22,
                      color: AppColors.secondary800,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${weather.temperature}°C',
                      style: AppFonts.heading.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.secondary900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cuaca hari ini: ${weather.condition}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.foreground,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      weather.suggestion,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: AppColors.neutral900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.neutral400),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary50,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.neutral400),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      LucideIcons.mapPin,
                      size: 13,
                      color: AppColors.secondary700,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      weather.locationLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.secondary900,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                key: const Key('weather-change-location'),
                onPressed: loading ? null : () => _pickLocation(context),
                icon: loading
                    ? const SizedBox.square(
                        dimension: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(LucideIcons.locateFixed, size: 14),
                label: const Text('Ganti lokasi'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.secondary800,
                  side: const BorderSide(color: AppColors.neutral400),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 32),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Data cuaca dari Open-Meteo',
            style: TextStyle(fontSize: 11, color: AppColors.neutral800),
          ),
        ],
      ),
    );
  }
}

class _LocationPickerSheet extends StatelessWidget {
  final WeatherLocationPreset selected;

  const _LocationPickerSheet({required this.selected});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.neutral500,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Pilih lokasi cuaca',
              style: AppFonts.heading.copyWith(
                fontSize: 20,
                color: AppColors.foreground,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Rekomendasi aktivitas outdoor/indoor menyesuaikan kota pilihanmu.',
              style: TextStyle(fontSize: 13, color: AppColors.neutral800),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: WeatherLocationPreset.presets.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: AppColors.neutral400),
                itemBuilder: (context, index) {
                  final preset = WeatherLocationPreset.presets[index];
                  final isSelected = preset.label == selected.label;
                  return ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: Icon(
                      LucideIcons.mapPin,
                      size: 18,
                      color: isSelected
                          ? AppColors.secondary700
                          : AppColors.neutral800,
                    ),
                    title: Text(
                      preset.label,
                      style: TextStyle(
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: AppColors.foreground,
                      ),
                    ),
                    trailing: isSelected
                        ? const Icon(
                            LucideIcons.check,
                            size: 18,
                            color: AppColors.secondary700,
                          )
                        : null,
                    onTap: () => Navigator.of(context).pop(preset),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
