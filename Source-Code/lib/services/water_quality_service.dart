import '../models/aquarium.dart';
import '../models/water_reading.dart';

enum ParameterStatus { good, watch, danger }

class WaterQualityService {
  const WaterQualityService();

  ParameterStatus evaluatePh(Aquarium tank, double ph) {
    if (ph < tank.phMin || ph > tank.phMax) {
      final distance = ph < tank.phMin ? tank.phMin - ph : ph - tank.phMax;
      return distance > 0.5 ? ParameterStatus.danger : ParameterStatus.watch;
    }
    final margin = (tank.phMax - tank.phMin) * 0.1;
    if (ph <= tank.phMin + margin || ph >= tank.phMax - margin) {
      return ParameterStatus.watch;
    }
    return ParameterStatus.good;
  }

  ParameterStatus evaluateAmmonia(Aquarium tank, double ammoniaPpm) {
    if (ammoniaPpm <= 0) return ParameterStatus.good;
    if (ammoniaPpm > tank.ammoniaMaxPpm) return ParameterStatus.danger;
    if (ammoniaPpm > tank.ammoniaMaxPpm * 0.5) return ParameterStatus.watch;
    return ParameterStatus.good;
  }

  ParameterStatus evaluateTemperature(Aquarium tank, double temperatureC) {
    if (temperatureC < tank.tempMinC || temperatureC > tank.tempMaxC) {
      final distance = temperatureC < tank.tempMinC
          ? tank.tempMinC - temperatureC
          : temperatureC - tank.tempMaxC;
      return distance > 2 ? ParameterStatus.danger : ParameterStatus.watch;
    }
    if (temperatureC <= tank.tempMinC + 1 || temperatureC >= tank.tempMaxC - 1) {
      return ParameterStatus.watch;
    }
    return ParameterStatus.good;
  }

  ParameterStatus overallStatus(Aquarium tank, WaterReading reading) {
    final statuses = [
      evaluatePh(tank, reading.ph),
      evaluateAmmonia(tank, reading.ammoniaPpm),
      evaluateTemperature(tank, reading.temperatureC),
    ];
    if (statuses.contains(ParameterStatus.danger)) return ParameterStatus.danger;
    if (statuses.contains(ParameterStatus.watch)) return ParameterStatus.watch;
    return ParameterStatus.good;
  }

  String statusLabel(ParameterStatus status) {
    switch (status) {
      case ParameterStatus.good:
        return 'Good';
      case ParameterStatus.watch:
        return 'Watch';
      case ParameterStatus.danger:
        return 'Danger';
    }
  }
}
