import 'dart:io';

import 'package:aquapet/data/fish_catalog_repository.dart';
import 'package:aquapet/models/aquarium.dart';
import 'package:aquapet/models/fish.dart';
import 'package:aquapet/services/compatibility_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const service = CompatibilityService();

  Aquarium tank({double volume = 100}) => Aquarium(
        id: 't1',
        name: 'Community',
        volumeLitres: volume,
        waterType: 'freshwater',
        startedOn: DateTime(2026, 1, 1),
        phMin: 6.5,
        phMax: 7.5,
        ammoniaMaxPpm: 0.25,
        tempMinC: 22,
        tempMaxC: 28,
      );

  FishSpecies neon = const FishSpecies(
    id: 'neon-tetra',
    commonName: 'Neon Tetra',
    scientificName: 'Paracheirodon innesi',
    minVolumeLitres: 40,
    tempMinC: 20,
    tempMaxC: 26,
    phMin: 6.0,
    phMax: 7.5,
    schoolingMin: 6,
    temperament: 'peaceful',
    adultSizeCm: 4,
    incompatibleWith: ['oscar', 'betta-splendens'],
  );

  FishSpecies cory = const FishSpecies(
    id: 'bronze-corydoras',
    commonName: 'Bronze Corydoras',
    scientificName: 'Corydoras aeneus',
    minVolumeLitres: 60,
    tempMinC: 22,
    tempMaxC: 26,
    phMin: 6.0,
    phMax: 7.8,
    schoolingMin: 6,
    temperament: 'peaceful',
    adultSizeCm: 6.5,
  );

  FishSpecies goldfish = const FishSpecies(
    id: 'goldfish',
    commonName: 'Fancy Goldfish',
    scientificName: 'Carassius auratus',
    minVolumeLitres: 110,
    tempMinC: 16,
    tempMaxC: 23,
    phMin: 7.0,
    phMax: 8.0,
    schoolingMin: 2,
    temperament: 'peaceful',
    adultSizeCm: 20,
  );

  FishSpecies ram = const FishSpecies(
    id: 'ram-cichlid',
    commonName: 'German Blue Ram',
    scientificName: 'Mikrogeophagus ramirezi',
    minVolumeLitres: 75,
    tempMinC: 26,
    tempMaxC: 30,
    phMin: 5.5,
    phMax: 7.0,
    schoolingMin: 2,
    temperament: 'peaceful',
    adultSizeCm: 7,
  );

  FishSpecies oscar = const FishSpecies(
    id: 'oscar',
    commonName: 'Oscar',
    scientificName: 'Astronotus ocellatus',
    minVolumeLitres: 280,
    tempMinC: 23,
    tempMaxC: 27,
    phMin: 6.5,
    phMax: 7.5,
    schoolingMin: 1,
    temperament: 'aggressive',
    adultSizeCm: 35,
    incompatibleWith: ['neon-tetra'],
  );

  final catalog = {
    for (final s in [neon, cory, goldfish, ram, oscar]) s.id: s,
  };

  TankFish entry(String id, int count) => TankFish(
        id: 'e-$id',
        aquariumId: 't1',
        speciesId: id,
        count: count,
        addedOn: DateTime(2026, 1, 1),
      );

  test('bundled fish_catalog.json loads cleanly with 30+ species', () {
    final json = File('assets/data/fish_catalog.json').readAsStringSync();
    final repo = FishCatalogRepository.fromJsonString(json);
    expect(repo.all.length, greaterThanOrEqualTo(30));
    expect(repo.byId('neon-tetra')?.commonName, 'Neon Tetra');
    expect(repo.search('tetra').length, greaterThanOrEqualTo(4));
  });

  test('compatible community roster returns compatible verdict', () {
    final report = service.evaluateRoster(
      tank: tank(volume: 100),
      roster: [entry('neon-tetra', 6), entry('bronze-corydoras', 6)],
      catalog: catalog,
    );
    expect(report.verdict, CompatibilityLevel.compatible);
    expect(report.issues, isEmpty);
    expect(report.safeTempMinC, 22);
    expect(report.safeTempMaxC, 26);
    expect(report.safePhMin, 6.0);
    expect(report.safePhMax, 7.5);
  });

  test('undersized schooling group returns caution', () {
    final report = service.evaluateRoster(
      tank: tank(volume: 100),
      roster: [entry('neon-tetra', 3)],
      catalog: catalog,
    );
    expect(report.verdict, CompatibilityLevel.caution);
    expect(report.issues.any((i) => i.title.contains('undersized')), isTrue);
  });

  test('no temperature overlap returns conflict', () {
    final report = service.evaluateRoster(
      tank: tank(volume: 200),
      roster: [entry('goldfish', 2), entry('ram-cichlid', 2)],
      catalog: catalog,
    );
    expect(report.verdict, CompatibilityLevel.conflict);
    expect(report.hasOverlapTemp, isFalse);
  });

  test('incompatible pair and small tank volume return conflict', () {
    final report = service.previewAddition(
      tank: tank(volume: 60),
      existingRoster: [entry('neon-tetra', 6)],
      candidate: oscar,
      count: 1,
      catalog: catalog,
    );
    expect(report.verdict, CompatibilityLevel.conflict);
    expect(report.issues.any((i) => i.title.contains('tank too small')), isTrue);
    expect(
        report.issues.any((i) => i.title.contains('Neon Tetra')), isTrue);
  });
}
