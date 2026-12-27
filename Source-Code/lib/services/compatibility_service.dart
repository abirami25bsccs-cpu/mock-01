import 'dart:math' as math;

import '../models/aquarium.dart';
import '../models/fish.dart';

enum CompatibilityLevel { compatible, caution, conflict }

class CompatibilityIssue {
  final CompatibilityLevel level;
  final String title;
  final String detail;
  final String suggestion;

  const CompatibilityIssue({
    required this.level,
    required this.title,
    required this.detail,
    required this.suggestion,
  });
}

class CompatibilityReport {
  final CompatibilityLevel verdict;
  final List<CompatibilityIssue> issues;
  final double? safeTempMinC;
  final double? safeTempMaxC;
  final double? safePhMin;
  final double? safePhMax;

  const CompatibilityReport({
    required this.verdict,
    required this.issues,
    this.safeTempMinC,
    this.safeTempMaxC,
    this.safePhMin,
    this.safePhMax,
  });

  bool get hasOverlapTemp =>
      safeTempMinC != null && safeTempMaxC != null && safeTempMinC! <= safeTempMaxC!;

  bool get hasOverlapPh =>
      safePhMin != null && safePhMax != null && safePhMin! <= safePhMax!;

  String get verdictLabel {
    switch (verdict) {
      case CompatibilityLevel.compatible:
        return 'Compatible';
      case CompatibilityLevel.caution:
        return 'Caution';
      case CompatibilityLevel.conflict:
        return 'Conflict';
    }
  }
}

/// Pure-Dart fish compatibility rules engine.
class CompatibilityService {
  const CompatibilityService();

  CompatibilityReport evaluateRoster({
    required Aquarium tank,
    required List<TankFish> roster,
    required Map<String, FishSpecies> catalog,
  }) {
    if (roster.isEmpty) {
      return const CompatibilityReport(
        verdict: CompatibilityLevel.compatible,
        issues: <CompatibilityIssue>[],
      );
    }

    final issues = <CompatibilityIssue>[];
    final countsBySpecies = <String, int>{};
    for (final entry in roster) {
      countsBySpecies[entry.speciesId] =
          (countsBySpecies[entry.speciesId] ?? 0) + entry.count;
    }

    final uniqueSpecies = <FishSpecies>[];
    for (final id in countsBySpecies.keys) {
      final species = catalog[id];
      if (species != null) uniqueSpecies.add(species);
    }

    if (uniqueSpecies.isEmpty) {
      return const CompatibilityReport(
        verdict: CompatibilityLevel.compatible,
        issues: <CompatibilityIssue>[],
      );
    }

    // 1. Water type mismatch
    for (final s in uniqueSpecies) {
      if (s.waterType != tank.waterType) {
        issues.add(CompatibilityIssue(
          level: CompatibilityLevel.conflict,
          title: '${s.commonName}: water type mismatch',
          detail:
              '${s.commonName} requires ${s.waterType} water, but ${tank.name} is set to ${tank.waterType}.',
          suggestion: 'Choose a species matching your tank water type.',
        ));
      }
    }

    // 2. Minimum tank volume
    for (final s in uniqueSpecies) {
      if (tank.volumeLitres < s.minVolumeLitres) {
        issues.add(CompatibilityIssue(
          level: CompatibilityLevel.conflict,
          title: '${s.commonName}: tank too small',
          detail:
              '${s.commonName} needs at least ${s.minVolumeLitres.toStringAsFixed(0)} L, but ${tank.name} is ${tank.volumeLitres.toStringAsFixed(0)} L.',
          suggestion: 'Upgrade to a larger tank or select a smaller species.',
        ));
      }
    }

    // 3. Schooling minimum
    for (final s in uniqueSpecies) {
      final count = countsBySpecies[s.id] ?? 0;
      if (s.schoolingMin > 1 && count < s.schoolingMin) {
        issues.add(CompatibilityIssue(
          level: CompatibilityLevel.caution,
          title: '${s.commonName}: undersized group',
          detail:
              'Currently $count kept, but ${s.commonName} thrives in groups of ${s.schoolingMin}+.',
          suggestion:
              'Add ${s.schoolingMin - count} more if your tank volume allows.',
        ));
      }
    }

    // 4. Temperature & pH overlap across all species
    var tempMin = uniqueSpecies.first.tempMinC;
    var tempMax = uniqueSpecies.first.tempMaxC;
    var phMin = uniqueSpecies.first.phMin;
    var phMax = uniqueSpecies.first.phMax;
    for (final s in uniqueSpecies.skip(1)) {
      tempMin = math.max(tempMin, s.tempMinC);
      tempMax = math.min(tempMax, s.tempMaxC);
      phMin = math.max(phMin, s.phMin);
      phMax = math.min(phMax, s.phMax);
    }

    if (tempMin > tempMax) {
      issues.add(CompatibilityIssue(
        level: CompatibilityLevel.conflict,
        title: 'No temperature overlap',
        detail:
            'Species in this tank have conflicting temperature needs (${tempMin.toStringAsFixed(0)} °C min vs ${tempMax.toStringAsFixed(0)} °C max).',
        suggestion:
            'Separate cool-water and warm-water fish into different tanks.',
      ));
    } else if (tank.tempMinC > tempMax || tank.tempMaxC < tempMin) {
      issues.add(CompatibilityIssue(
        level: CompatibilityLevel.caution,
        title: 'Tank temperature target outside species range',
        detail:
            'Shared species range is ${tempMin.toStringAsFixed(0)}–${tempMax.toStringAsFixed(0)} °C, while tank target is ${tank.tempMinC.toStringAsFixed(0)}–${tank.tempMaxC.toStringAsFixed(0)} °C.',
        suggestion: 'Adjust the aquarium target temperature range.',
      ));
    }

    if (phMin > phMax) {
      issues.add(CompatibilityIssue(
        level: CompatibilityLevel.conflict,
        title: 'No pH overlap',
        detail:
            'Species in this tank have conflicting pH needs (${phMin.toStringAsFixed(1)} min vs ${phMax.toStringAsFixed(1)} max).',
        suggestion: 'Keep fish with overlapping pH preferences together.',
      ));
    } else if (tank.phMin > phMax || tank.phMax < phMin) {
      issues.add(CompatibilityIssue(
        level: CompatibilityLevel.caution,
        title: 'Tank pH target outside species range',
        detail:
            'Shared species range is pH ${phMin.toStringAsFixed(1)}–${phMax.toStringAsFixed(1)}, while tank target is ${tank.phMin.toStringAsFixed(1)}–${tank.phMax.toStringAsFixed(1)}.',
        suggestion: 'Adjust the aquarium target pH range.',
      ));
    }

    // 5. Explicit problem pairs (including same-species incompatibility)
    final reportedPairs = <String>{};
    for (final s in uniqueSpecies) {
      final count = countsBySpecies[s.id] ?? 0;
      if (count > 1 && s.incompatibleWith.contains(s.id)) {
        final key = '${s.id}::${s.id}';
        if (reportedPairs.add(key)) {
          issues.add(CompatibilityIssue(
            level: CompatibilityLevel.conflict,
            title: '${s.commonName}: keep solitary',
            detail:
                'Keeping $count ${s.commonName} together can cause territorial fighting.',
            suggestion: 'House only one ${s.commonName} per aquarium.',
          ));
        }
      }
    }

    for (var i = 0; i < uniqueSpecies.length; i++) {
      for (var j = i + 1; j < uniqueSpecies.length; j++) {
        final a = uniqueSpecies[i];
        final b = uniqueSpecies[j];
        final ids = [a.id, b.id]..sort();
        final pairKey = '${ids[0]}::${ids[1]}';
        if (a.incompatibleWith.contains(b.id) ||
            b.incompatibleWith.contains(a.id)) {
          if (reportedPairs.add(pairKey)) {
            issues.add(CompatibilityIssue(
              level: CompatibilityLevel.conflict,
              title: '${a.commonName} & ${b.commonName}',
              detail:
                  'Known incompatibility between ${a.commonName} and ${b.commonName}.',
              suggestion:
                  'Separate these species or pick calmer, similarly sized tankmates.',
            ));
          }
          continue;
        }

        // 6. General temperament caution / conflict
        if ((a.temperament == 'aggressive' && b.temperament == 'peaceful') ||
            (b.temperament == 'aggressive' && a.temperament == 'peaceful')) {
          if (reportedPairs.add(pairKey)) {
            issues.add(CompatibilityIssue(
              level: CompatibilityLevel.conflict,
              title: 'Temperament mismatch: ${a.commonName} & ${b.commonName}',
              detail:
                  'Aggressive species may harass or prey on peaceful tankmates.',
              suggestion: 'Keep aggressive fish with robust, compatible species.',
            ));
          }
        } else if ((a.temperament == 'semi-aggressive' &&
                b.temperament == 'peaceful') ||
            (b.temperament == 'semi-aggressive' &&
                a.temperament == 'peaceful')) {
          if (reportedPairs.add(pairKey)) {
            issues.add(CompatibilityIssue(
              level: CompatibilityLevel.caution,
              title: 'Monitor ${a.commonName} & ${b.commonName}',
              detail:
                  'Semi-aggressive behaviour can stress peaceful tankmates if space is tight.',
              suggestion: 'Provide hiding spots and watch for fin-nipping.',
            ));
          }
        }
      }
    }

    var verdict = CompatibilityLevel.compatible;
    for (final issue in issues) {
      if (issue.level == CompatibilityLevel.conflict) {
        verdict = CompatibilityLevel.conflict;
        break;
      }
      if (issue.level == CompatibilityLevel.caution) {
        verdict = CompatibilityLevel.caution;
      }
    }

    return CompatibilityReport(
      verdict: verdict,
      issues: issues,
      safeTempMinC: tempMin <= tempMax ? tempMin : null,
      safeTempMaxC: tempMin <= tempMax ? tempMax : null,
      safePhMin: phMin <= phMax ? phMin : null,
      safePhMax: phMin <= phMax ? phMax : null,
    );
  }

  CompatibilityReport previewAddition({
    required Aquarium tank,
    required List<TankFish> existingRoster,
    required FishSpecies candidate,
    required int count,
    required Map<String, FishSpecies> catalog,
  }) {
    final extended = <TankFish>[
      ...existingRoster,
      TankFish(
        id: '__preview__',
        aquariumId: tank.id,
        speciesId: candidate.id,
        count: count,
        addedOn: DateTime.now(),
      ),
    ];
    final extendedCatalog = <String, FishSpecies>{
      ...catalog,
      candidate.id: candidate,
    };
    return evaluateRoster(
      tank: tank,
      roster: extended,
      catalog: extendedCatalog,
    );
  }
}
