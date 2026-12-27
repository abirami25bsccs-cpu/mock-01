class FeedingSchedule {
  static int _sequence = 0;

  final String id;
  final String aquariumId;
  final String foodName;
  final String amount;
  final List<String> timesOfDay; // "HH:mm", sorted ascending
  final List<int> daysOfWeek; // 1 = Monday ... 7 = Sunday
  final bool isPaused;

  const FeedingSchedule({
    required this.id,
    required this.aquariumId,
    required this.foodName,
    required this.amount,
    required this.timesOfDay,
    required this.daysOfWeek,
    this.isPaused = false,
  });

  factory FeedingSchedule.create({
    required String aquariumId,
    required String foodName,
    required String amount,
    required List<String> timesOfDay,
    required List<int> daysOfWeek,
    bool isPaused = false,
  }) {
    final times = timesOfDay.map((t) => t.trim()).toList()..sort();
    final days = daysOfWeek.toSet().toList()..sort();
    return FeedingSchedule(
      id: 'feed-sched-${DateTime.now().microsecondsSinceEpoch}-${++_sequence}',
      aquariumId: aquariumId,
      foodName: foodName.trim(),
      amount: amount.trim(),
      timesOfDay: times.isEmpty ? ['08:00'] : times,
      daysOfWeek: days.isEmpty ? [1, 2, 3, 4, 5, 6, 7] : days,
      isPaused: isPaused,
    );
  }

  FeedingSchedule copyWith({
    String? id,
    String? aquariumId,
    String? foodName,
    String? amount,
    List<String>? timesOfDay,
    List<int>? daysOfWeek,
    bool? isPaused,
  }) =>
      FeedingSchedule(
        id: id ?? this.id,
        aquariumId: aquariumId ?? this.aquariumId,
        foodName: foodName ?? this.foodName,
        amount: amount ?? this.amount,
        timesOfDay: timesOfDay ?? this.timesOfDay,
        daysOfWeek: daysOfWeek ?? this.daysOfWeek,
        isPaused: isPaused ?? this.isPaused,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'aquariumId': aquariumId,
        'foodName': foodName,
        'amount': amount,
        'timesOfDay': timesOfDay,
        'daysOfWeek': daysOfWeek,
        'isPaused': isPaused,
      };

  factory FeedingSchedule.fromJson(Map<String, dynamic> json) =>
      FeedingSchedule(
        id: json['id'] as String,
        aquariumId: json['aquariumId'] as String,
        foodName: json['foodName'] as String,
        amount: json['amount'] as String,
        timesOfDay: (json['timesOfDay'] as List<dynamic>)
            .map((e) => e as String)
            .toList(),
        daysOfWeek: (json['daysOfWeek'] as List<dynamic>)
            .map((e) => (e as num).toInt())
            .toList(),
        isPaused: (json['isPaused'] as bool?) ?? false,
      );
}

class FeedingLog {
  static int _sequence = 0;

  final String id;
  final String scheduleId;
  final String aquariumId;
  final DateTime fedAt;
  final String actualAmount;
  final String? note;

  const FeedingLog({
    required this.id,
    required this.scheduleId,
    required this.aquariumId,
    required this.fedAt,
    required this.actualAmount,
    this.note,
  });

  factory FeedingLog.create({
    required String scheduleId,
    required String aquariumId,
    required String actualAmount,
    DateTime? fedAt,
    String? note,
  }) {
    final now = DateTime.now();
    return FeedingLog(
      id: 'feed-log-${now.microsecondsSinceEpoch}-${++_sequence}',
      scheduleId: scheduleId,
      aquariumId: aquariumId,
      fedAt: fedAt ?? now,
      actualAmount: actualAmount.trim(),
      note: (note?.trim().isEmpty ?? true) ? null : note!.trim(),
    );
  }

  FeedingLog copyWith({
    String? id,
    String? scheduleId,
    String? aquariumId,
    DateTime? fedAt,
    String? actualAmount,
    String? note,
  }) =>
      FeedingLog(
        id: id ?? this.id,
        scheduleId: scheduleId ?? this.scheduleId,
        aquariumId: aquariumId ?? this.aquariumId,
        fedAt: fedAt ?? this.fedAt,
        actualAmount: actualAmount ?? this.actualAmount,
        note: note ?? this.note,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'scheduleId': scheduleId,
        'aquariumId': aquariumId,
        'fedAt': fedAt.toIso8601String(),
        'actualAmount': actualAmount,
        'note': note,
      };

  factory FeedingLog.fromJson(Map<String, dynamic> json) => FeedingLog(
        id: json['id'] as String,
        scheduleId: json['scheduleId'] as String,
        aquariumId: json['aquariumId'] as String,
        fedAt: DateTime.parse(json['fedAt'] as String),
        actualAmount: json['actualAmount'] as String,
        note: json['note'] as String?,
      );
}
