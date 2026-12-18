import 'mission_status.dart';

/// Datos fijos de una misión. El estado vive en el controlador.
class FamilyMission {
  const FamilyMission({
    required this.id,
    required this.position,
    required this.name,
    required this.person,
  });

  final String id;

  /// 0..5
  final int position;

  /// Nombre interno (nunca se muestra mientras la misión esté bloqueada).
  final String name;

  /// Familiar que confirma. Solo se enseña cuando la misión está completada.
  final String person;

  int get number => position + 1;
}

class MissionState {
  MissionState(this.mission, this.status);
  final FamilyMission mission;
  MissionStatus status;
}
