import '../../../core/constants/app_assets.dart';
import '../models/family_mission.dart';

/// Las seis misiones, en orden.
const List<FamilyMission> familyMissions = [
  FamilyMission(id: 'kiss', position: 0, name: 'Besito', person: 'Papá'),
  FamilyMission(id: 'hug', position: 1, name: 'Abrazo', person: 'Lela'),
  FamilyMission(id: 'dance', position: 2, name: 'Baile', person: 'Tía Javi'),
  FamilyMission(id: 'bite', position: 3, name: 'Mordidita', person: 'Mamá'),
  FamilyMission(id: 'rps', position: 4, name: 'Cachipún', person: 'Tío Marce'),
  FamilyMission(id: 'hair', position: 5, name: 'Peinado', person: 'Osmany'),
];

/// Ajustes configurables de las misiones.
class MissionConfig {
  MissionConfig._();

  /// Duración del escaneo de confirmación (más corto que los de identidad).
  static double scanSeconds = 2;

  /// Abrazo de la Lela.
  static int hugSeconds = 10;

  /// Baile con la tía Javi.
  static int danceSeconds = 15;

  /// Segundo de la canción desde el que empieza el baile.
  static int danceStartSecond = 27;

  /// Música de fondo de las misiones (a la que se vuelve tras el baile).
  static const missionMusic = Music.finale;

  /// Pista local sustituible por la canción elegida.
  static const danceAsset = 'audio/music/kpop_dance.mp3';
}
