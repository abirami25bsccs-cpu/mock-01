/// Bundled catalog species record used by CompatibilityService.
class FishSpecies {
  final String id;
  final String commonName;
  final String scientificName;
  final String waterType;
  final double minVolumeLitres;
  final double tempMinC;
  final double tempMaxC;
  final double phMin;
  final double phMax;
  final int schoolingMin;
  final String temperament;
  final double adultSizeCm;
  final String swimLevel;
  final String diet;
  final List<String> incompatibleWith;
  final String notes;

  const FishSpecies({
    required this.id,
    required this.commonName,
    required this.scientificName,
    this.waterType = 'freshwater',
    required this.minVolumeLitres,
    required this.tempMinC,
    required this.tempMaxC,
    required this.phMin,
    required this.phMax,
    this.schoolingMin = 1,
    this.temperament = 'peaceful',
    required this.adultSizeCm,
    this.swimLevel = 'mid',
    this.diet = 'omnivore',
    this.incompatibleWith = const <String>[],
    this.notes = '',
  });

  factory FishSpecies.fromJson(Map<String, dynamic> json) => FishSpecies(
        id: json['id'] as String,
        commonName: json['commonName'] as String,
        scientificName: json['scientificName'] as String,
        waterType: json['waterType'] as String? ?? 'freshwater',
        minVolumeLitres: (json['minVolumeLitres'] as num).toDouble(),
        tempMinC: (json['tempMinC'] as num).toDouble(),
        tempMaxC: (json['tempMaxC'] as num).toDouble(),
        phMin: (json['phMin'] as num).toDouble(),
        phMax: (json['phMax'] as num).toDouble(),
        schoolingMin: (json['schoolingMin'] as num?)?.toInt() ?? 1,
        temperament: json['temperament'] as String? ?? 'peaceful',
        adultSizeCm: (json['adultSizeCm'] as num).toDouble(),
        swimLevel: json['swimLevel'] as String? ?? 'mid',
        diet: json['diet'] as String? ?? 'omnivore',
        incompatibleWith: (json['incompatibleWith'] as List<dynamic>? ??
                const <dynamic>[])
            .map((e) => e.toString())
            .toList(growable: false),
        notes: json['notes'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'commonName': commonName,
        'scientificName': scientificName,
        'waterType': waterType,
        'minVolumeLitres': minVolumeLitres,
        'tempMinC': tempMinC,
        'tempMaxC': tempMaxC,
        'phMin': phMin,
        'phMax': phMax,
        'schoolingMin': schoolingMin,
        'temperament': temperament,
        'adultSizeCm': adultSizeCm,
        'swimLevel': swimLevel,
        'diet': diet,
        'incompatibleWith': incompatibleWith,
        'notes': notes,
      };
}

/// A fish species entry kept inside a specific aquarium.
class TankFish {
  final String id;
  final String aquariumId;
  final String speciesId;
  final int count;
  final String nickname;
  final DateTime addedOn;
  final bool overrideAcknowledged;

  const TankFish({
    required this.id,
    required this.aquariumId,
    required this.speciesId,
    required this.count,
    this.nickname = '',
    required this.addedOn,
    this.overrideAcknowledged = false,
  });

  TankFish copyWith({
    String? id,
    String? aquariumId,
    String? speciesId,
    int? count,
    String? nickname,
    DateTime? addedOn,
    bool? overrideAcknowledged,
  }) =>
      TankFish(
        id: id ?? this.id,
        aquariumId: aquariumId ?? this.aquariumId,
        speciesId: speciesId ?? this.speciesId,
        count: count ?? this.count,
        nickname: nickname ?? this.nickname,
        addedOn: addedOn ?? this.addedOn,
        overrideAcknowledged:
            overrideAcknowledged ?? this.overrideAcknowledged,
      );

  factory TankFish.fromJson(Map<String, dynamic> json) => TankFish(
        id: json['id'] as String,
        aquariumId: json['aquariumId'] as String,
        speciesId: json['speciesId'] as String,
        count: (json['count'] as num).toInt(),
        nickname: json['nickname'] as String? ?? '',
        addedOn: DateTime.parse(json['addedOn'] as String),
        overrideAcknowledged: json['overrideAcknowledged'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'aquariumId': aquariumId,
        'speciesId': speciesId,
        'count': count,
        'nickname': nickname,
        'addedOn': addedOn.toIso8601String(),
        'overrideAcknowledged': overrideAcknowledged,
      };
}
