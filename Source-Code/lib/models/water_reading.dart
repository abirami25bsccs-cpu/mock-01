class WaterReading {
  static int _sequence = 0;

  final String id;
  final String aquariumId;
  final DateTime recordedAt;
  final double ph;
  final double ammoniaPpm;
  final double temperatureC;
  final String? note;

  const WaterReading({
    required this.id,
    required this.aquariumId,
    required this.recordedAt,
    required this.ph,
    required this.ammoniaPpm,
    required this.temperatureC,
    this.note,
  });

  factory WaterReading.create({
    required String aquariumId,
    required double ph,
    required double ammoniaPpm,
    required double temperatureC,
    DateTime? recordedAt,
    String? note,
  }) {
    final now = DateTime.now();
    final sequence = ++_sequence;
    return WaterReading(
      id: '${now.microsecondsSinceEpoch}-$sequence-$aquariumId',
      aquariumId: aquariumId,
      recordedAt: recordedAt ?? now,
      ph: ph,
      ammoniaPpm: ammoniaPpm,
      temperatureC: temperatureC,
      note: (note?.trim().isEmpty ?? true) ? null : note!.trim(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'aquariumId': aquariumId,
        'recordedAt': recordedAt.toIso8601String(),
        'ph': ph,
        'ammoniaPpm': ammoniaPpm,
        'temperatureC': temperatureC,
        'note': note,
      };

  factory WaterReading.fromJson(Map<String, dynamic> json) => WaterReading(
        id: json['id'] as String,
        aquariumId: json['aquariumId'] as String,
        recordedAt: DateTime.parse(json['recordedAt'] as String),
        ph: (json['ph'] as num).toDouble(),
        ammoniaPpm: (json['ammoniaPpm'] as num).toDouble(),
        temperatureC: (json['temperatureC'] as num).toDouble(),
        note: json['note'] as String?,
      );
}
