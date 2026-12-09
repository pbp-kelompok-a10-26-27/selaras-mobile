/// Outdoor/indoor activity advice interpreted from Open-Meteo by `weather.py`.
class WeatherAdvice {
  final int temperature;
  final String condition;
  final String icon;
  final bool isOutdoorFriendly;
  final String suggestion;
  final String locationLabel;
  final bool isCustomLocation;
  final double latitude;
  final double longitude;
  final bool isFallback;

  const WeatherAdvice({
    required this.temperature,
    required this.condition,
    required this.icon,
    required this.isOutdoorFriendly,
    required this.suggestion,
    required this.locationLabel,
    this.isCustomLocation = false,
    required this.latitude,
    required this.longitude,
    this.isFallback = false,
  });

  factory WeatherAdvice.fromJson(Map<String, dynamic> json) {
    final condition = (json['condition'] ?? '').toString();
    final suggestion = (json['suggestion'] ?? '').toString();
    if (condition.isEmpty || suggestion.isEmpty) {
      throw const FormatException('Incomplete weather advice payload');
    }
    return WeatherAdvice(
      temperature: _parseInt(json['temperature'], fallback: 28),
      condition: condition,
      icon: (json['icon'] ?? 'cloud-sun').toString(),
      isOutdoorFriendly: json['is_outdoor_friendly'] != false,
      suggestion: suggestion,
      locationLabel: (json['location_label'] ?? 'Jakarta (bawaan)').toString(),
      isCustomLocation: json['is_custom_location'] == true,
      latitude: _parseDouble(json['latitude'], fallback: -6.2088),
      longitude: _parseDouble(json['longitude'], fallback: 106.8456),
      isFallback: json['is_fallback'] == true,
    );
  }
}

int _parseInt(Object? value, {required int fallback}) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

double _parseDouble(Object? value, {required double fallback}) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}
