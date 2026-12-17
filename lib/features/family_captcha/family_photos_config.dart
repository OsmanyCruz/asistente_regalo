import 'package:flutter/painting.dart';

/// Personas que pueden aparecer en una foto.
enum Person { agustina, osmany, mama }

/// Configuración de una foto del CAPTCHA familiar.
///
/// Para sustituir una foto basta con copiar el archivo a [path]
/// (assets/images/family/…). La lógica usa [people], no la posición.
class FamilyPhoto {
  const FamilyPhoto({
    required this.id,
    required this.path,
    required this.people,
    this.alignment = Alignment.center,
  });

  final String id;
  final String path;
  final Set<Person> people;

  /// Encuadre con BoxFit.cover (p. ej. Alignment.topCenter para no cortar rostros).
  final Alignment alignment;
}

/// Orden = posición inicial en la cuadrícula 3x3.
const List<FamilyPhoto> familyPhotos = [
  FamilyPhoto(
    id: 'foto1',
    path: 'assets/images/family/agustina_01.webp',
    people: {Person.agustina},
  ),
  FamilyPhoto(
    id: 'foto2',
    path: 'assets/images/family/osmany_01.webp',
    people: {Person.osmany},
  ),
  FamilyPhoto(
    id: 'foto3',
    path: 'assets/images/family/mama_01.webp',
    people: {Person.mama},
  ),
  FamilyPhoto(
    id: 'foto4',
    path: 'assets/images/family/mama_agustina.webp',
    people: {Person.mama, Person.agustina},
  ),
  FamilyPhoto(
    id: 'foto5',
    path: 'assets/images/family/familia_01.webp',
    people: {Person.agustina, Person.mama, Person.osmany},
  ),
  FamilyPhoto(
    id: 'foto6',
    path: 'assets/images/family/osmany_agustina.webp',
    people: {Person.osmany, Person.agustina},
  ),
  FamilyPhoto(
    id: 'foto7',
    path: 'assets/images/family/osmany_02.webp',
    people: {Person.osmany},
  ),
  FamilyPhoto(
    id: 'foto8',
    path: 'assets/images/family/mama_osmany.webp',
    people: {Person.mama, Person.osmany},
  ),
  FamilyPhoto(
    id: 'foto9',
    path: 'assets/images/family/agustina_02.webp',
    people: {Person.agustina},
  ),
];
