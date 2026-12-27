class WaterChangeSchedule {
  static int _sequence = 0;

  final String id;
  final String aquariumId;
  final int intervalDays;
  final double percent;
  final bool isPaused;

  const WaterChangeSchedule({
    required this.id,
    required this.aquariumId,
    required this.intervalDays,
    required this.percent,
    this.isPaused = false,
  });

  factory WaterChangeSchedule.create({
    required String aquariumId,
    required int intervalDays,
    required double percent,
    bool isPaused = false,
  }) {
    return WaterChangeSchedule(
      id: 'wc-sched-${DateTime.now().microsecondsSinceEpoch}-${++_sequence}',
      aquariumId: aquariumId,
      intervalDays: intervalDays,
      percent: percent,
      isPaused: isPaused,
    );
  }

  WaterChangeSchedule copyWith({
    String? id,
    String? aquariumId,
    int? intervalDays,
    double? percent,
    bool? isPaused,
  }) =>
      WaterChangeSchedule(
        id: id ?? this.id,
        aquariumId: aquariumId ?? this.aquariumId,
        intervalDays: intervalDays ?? this.intervalDays,
        percent: percent ?? this.percent,
        isPaused: isPaused ?? this.isPaused,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'aquariumId': aquariumId,
        'intervalDays': intervalDays,
        'percent': percent,
        'isPaused': isPaused,
      };

  factory WaterChangeSchedule.fromJson(Map<String, dynamic> json) =>
      WaterChangeSchedule(
        id: json['id'] as String,
        aquariumId: json['aquariumId'] as String,
        intervalDays: (json['intervalDays'] as num).toInt(),
        percent: (json['percent'] as num).toDouble(),
        isPaused: (json['isPaused'] as bool?) ?? false,
      );
}

class WaterChangeLog {
  static int _sequence = 0;

  final String id;
  final String aquariumId;
  final DateTime changedAt;
  final double percent;
  final double litresChanged;
  final String? products;
  final bool gravelVacuum;
  final String? note;

  const WaterChangeLog({
    required this.id,
    required this.aquariumId,
    required this.changedAt,
    required this.percent,
    required this.litresChanged,
    this.products,
    this.gravelVacuum = false,
    this.note,
  });

  factory WaterChangeLog.create({
    required String aquariumId,
    required double percent,
    required double litresChanged,
    DateTime? changedAt,
    String? products,
    bool gravelVacuum = false,
    String? note,
  }) {
    final now = DateTime.now();
    return WaterChangeLog(
      id: 'wc-log-${now.microsecondsSinceEpoch}-${++_sequence}',
      aquariumId: aquariumId,
      changedAt: changedAt ?? now,
      percent: percent,
      litresChanged: litresChanged,
      products: (products?.trim().isEmpty ?? true) ? null : products!.trim(),
      gravelVacuum: gravelVacuum,
      note: (note?.trim().isEmpty ?? true) ? null : note!.trim(),
    );
  }

  WaterChangeLog copyWith({
    String? id,
    String? aquariumId,
    DateTime? changedAt,
    double? percent,
    double? litresChanged,
    String? products,
    bool? gravelVacuum,
    String? note,
  }) =>
      WaterChangeLog(
        id: id ?? this.id,
        aquariumId: aquariumId ?? this.aquariumId,
        changedAt: changedAt ?? this.changedAt,
        percent: percent ?? this.percent,
        litresChanged: litresChanged ?? this.litresChanged,
        products: products ?? this.products,
        gravelVacuum: gravelVacuum ?? this.gravelVacuum,
        note: note ?? this.note,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'aquariumId': aquariumId,
        'changedAt': changedAt.toIso8601String(),
        'percent': percent,
        'litresChanged': litresChanged,
        'products': products,
        'gravelVacuum': gravelVacuum,
        'note': note,
      };

  factory WaterChangeLog.fromJson(Map<String, dynamic> json) =>
      WaterChangeLog(
        id: json['id'] as String,
        aquariumId: json['aquariumId'] as String,
        changedAt: DateTime.parse(json['changedAt'] as String),
        percent: (json['percent'] as num).toDouble(),
        litresChanged: (json['litresChanged'] as num).toDouble(),
        products: json['products'] as String?,
        gravelVacuum: (json['gravelVacuum'] as bool?) ?? false,
        note: json['note'] as String?,
      );
}
