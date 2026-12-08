import 'challenge.dart';

/// Shared community-wide goal returned by `/api/v1/challenges/community-goals/`.
class CommunityGoal {
  final int id;
  final String title;
  final String description;
  final ChallengeGoalType goalType;
  final int current;
  final int target;
  final int percent;
  final bool reached;
  final int? mine;
  final String unit;
  final int daysLeft;
  final String actionLabel;
  final DateTime? startDate;
  final DateTime? endDate;

  const CommunityGoal({
    required this.id,
    required this.title,
    this.description = '',
    required this.goalType,
    required this.current,
    required this.target,
    required this.percent,
    required this.reached,
    this.mine,
    required this.unit,
    this.daysLeft = 0,
    this.actionLabel = '',
    this.startDate,
    this.endDate,
  });

  bool get isMoney => goalType.isMoney;

  factory CommunityGoal.fromJson(Map<String, dynamic> json) {
    // Support both flat serializer output and `services.goal_progress()` nested `goal`.
    final goalSource = json['goal'] is Map<String, dynamic>
        ? json['goal'] as Map<String, dynamic>
        : json;

    final id = _nullableInt(goalSource['id'] ?? json['id']);
    final title = (goalSource['title'] ?? json['title'] ?? '').toString();
    if (id == null || title.isEmpty) {
      throw const FormatException('Incomplete community goal payload');
    }

    final goalType = ChallengeGoalType.fromApi(
      (goalSource['goal_type'] ?? json['goal_type'])?.toString(),
    );
    final current = _nullableInt(json['current']) ?? 0;
    final rawTarget = _nullableInt(json['target'] ?? goalSource['target']) ?? 1;
    final target = rawTarget > 0 ? rawTarget : 1;
    final computedPercent = ((current * 100) ~/ target).clamp(0, 100);
    final percent = (_nullableInt(json['percent']) ?? computedPercent).clamp(
      0,
      100,
    );
    final reached = json['reached'] is bool
        ? json['reached'] as bool
        : current >= target;

    return CommunityGoal(
      id: id,
      title: title,
      description: (goalSource['description'] ?? json['description'] ?? '')
          .toString(),
      goalType: goalType,
      current: current,
      target: target,
      percent: percent,
      reached: reached,
      mine: _nullableInt(json['mine']),
      unit: (json['unit'] ?? goalType.unit).toString(),
      daysLeft: (_nullableInt(json['days_left']) ?? 0).clamp(0, 99999),
      actionLabel: (json['action_label'] ?? '').toString(),
      startDate: DateTime.tryParse(
        (goalSource['start_date'] ?? json['start_date'] ?? '').toString(),
      ),
      endDate: DateTime.tryParse(
        (goalSource['end_date'] ?? json['end_date'] ?? '').toString(),
      ),
    );
  }
}

int? _nullableInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}
