/// A single aquarium with its volume and safe target ranges for manual tests.
class Aquarium {
  static int _sequence = 0;

  final String id;
  final String name;
  final double volumeLitres;
  final String waterType; // 'freshwater' | 'saltwater'
  final DateTime startedOn;
  final double phMin;
  final double phMax;
  final double ammoniaMaxPpm;
  final double tempMinC;
  final double tempMaxC;

  const Aquarium({
    required this.id,
    required this.name,
    required this.volumeLitres,
    required this.waterType,
    required this.startedOn,
    required this.phMin,
    required this.phMax,
    required this.ammoniaMaxPpm,
    required this.tempMinC,
    required this.tempMaxC,
  });

  factory Aquarium.create({
    required String name,
    required double volumeLitres,
    String waterType = 'freshwater',
    DateTime? startedOn,
    double? phMin,
    double? phMax,
    double? ammoniaMaxPpm,
    double? tempMinC,
    double? tempMaxC,
  }) {
    return Aquarium(
      id: '${DateTime.now().microsecondsSinceEpoch}-${++_sequence}',
      name: name.trim(),
      volumeLitres: volumeLitres,
      waterType: waterType,
      startedOn: startedOn ?? DateTime.now(),
      phMin: phMin ?? 6.5,
      phMax: phMax ?? 7.8,
      ammoniaMaxPpm: ammoniaMaxPpm ?? 0.25,
      tempMinC: tempMinC ?? 22.0,
      tempMaxC: tempMaxC ?? 28.0,
    );
  }

  Aquarium copyWith({
    String? id,
    String? name,
    double? volumeLitres,
    String? waterType,
    DateTime? startedOn,
    double? phMin,
    double? phMax,
    double? ammoniaMaxPpm,
    double? tempMinC,
    double? tempMaxC,
  }) {
    return Aquarium(
      id: id ?? this.id,
      name: name ?? this.name,
      volumeLitres: volumeLitres ?? this.volumeLitres,
      waterType: waterType ?? this.waterType,
      startedOn: startedOn ?? this.startedOn,
      phMin: phMin ?? this.phMin,
      phMax: phMax ?? this.phMax,
      ammoniaMaxPpm: ammoniaMaxPpm ?? this.ammoniaMaxPpm,
      tempMinC: tempMinC ?? this.tempMinC,
      tempMaxC: tempMaxC ?? this.tempMaxC,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'volumeLitres': volumeLitres,
        'waterType': waterType,
        'startedOn': startedOn.toIso8601String(),
        'phMin': phMin,
        'phMax': phMax,
        'ammoniaMaxPpm': ammoniaMaxPpm,
        'tempMinC': tempMinC,
        'tempMaxC': tempMaxC,
      };

  factory Aquarium.fromJson(Map<String, dynamic> json) => Aquarium(
        id: json['id'] as String,
        name: json['name'] as String,
        volumeLitres: (json['volumeLitres'] as num).toDouble(),
        waterType: (json['waterType'] as String?) ?? 'freshwater',
        startedOn: DateTime.parse(json['startedOn'] as String),
        phMin: (json['phMin'] as num).toDouble(),
        phMax: (json['phMax'] as num).toDouble(),
        ammoniaMaxPpm: (json['ammoniaMaxPpm'] as num).toDouble(),
        tempMinC: (json['tempMinC'] as num).toDouble(),
        tempMaxC: (json['tempMaxC'] as num).toDouble(),
      );
}
