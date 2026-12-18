import 'package:flutter/painting.dart';

/// Personas que pueden aparecer en una foto.
enum Person { agustina, osmany, mama, famoso }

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
///
/// Fotos recortadas en cuadrado (512 px) con la cara centrada, en
/// assets/images/family/. Osmany (las correctas): osmany_01 … osmany_03.
/// Señuelos: famoso_*.
const List<FamilyPhoto> familyPhotos = [
  FamilyPhoto(
    id: 'foto1',
    path: 'assets/images/family/famoso_fede.jpg',
    people: {Person.famoso},
  ),
  FamilyPhoto(
    id: 'foto2',
    path: 'assets/images/family/osmany_01.jpg',
    people: {Person.osmany},
  ),
  FamilyPhoto(
    id: 'foto3',
    path: 'assets/images/family/famoso_twice.jpg',
    people: {Person.famoso},
  ),
  FamilyPhoto(
    id: 'foto4',
    path: 'assets/images/family/famoso_trueno.jpg',
    people: {Person.famoso},
  ),
  FamilyPhoto(
    id: 'foto5',
    path: 'assets/images/family/famoso_caine.webp',
    people: {Person.famoso},
  ),
  FamilyPhoto(
    id: 'foto6',
    path: 'assets/images/family/osmany_02.jpg',
    people: {Person.osmany},
  ),
  FamilyPhoto(
    id: 'foto7',
    path: 'assets/images/family/osmany_03.jpg',
    people: {Person.osmany},
  ),
  FamilyPhoto(
    id: 'foto8',
    path: 'assets/images/family/famoso_illit.webp',
    people: {Person.famoso},
  ),
  FamilyPhoto(
    id: 'foto9',
    path: 'assets/images/family/famoso_robleis.jpg',
    people: {Person.famoso},
  ),
];
