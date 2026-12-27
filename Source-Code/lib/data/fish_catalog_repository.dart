import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/fish.dart';

/// Loads the bundled offline fish species catalog from assets.
class FishCatalogRepository {
  static const String assetPath = 'assets/data/fish_catalog.json';

  final List<FishSpecies> _species;
  final Map<String, FishSpecies> _byId;

  FishCatalogRepository(List<FishSpecies> species)
      : _species = List.unmodifiable(species),
        _byId = {for (final s in species) s.id: s};

  static Future<FishCatalogRepository> loadFromAssets([
    AssetBundle? bundle,
  ]) async {
    final source = bundle ?? rootBundle;
    final raw = await source.loadString(assetPath);
    return fromJsonString(raw);
  }

  static FishCatalogRepository fromJsonString(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    final list = decoded
        .map((item) => FishSpecies.fromJson(
              Map<String, dynamic>.from(item as Map<String, dynamic>),
            ))
        .toList();
    list.sort((a, b) => a.commonName.compareTo(b.commonName));
    return FishCatalogRepository(list);
  }

  List<FishSpecies> get all => _species;

  FishSpecies? byId(String id) => _byId[id];

  List<FishSpecies> search(String query) {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) return _species;
    return _species
        .where((s) =>
            s.commonName.toLowerCase().contains(trimmed) ||
            s.scientificName.toLowerCase().contains(trimmed) ||
            s.temperament.toLowerCase().contains(trimmed))
        .toList();
  }
}
