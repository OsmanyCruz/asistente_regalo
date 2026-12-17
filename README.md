# Una sorpresa para Agustina

Experiencia navideña interactiva en Flutter (Android y web).

- `flutter run` — ejecutar
- `flutter test` / `flutter analyze` — pruebas y análisis
- `flutter build apk --release` — APK de Android
- `flutter build web --release` — versión web

## Despliegue

Cada push a `main` ejecuta CI y publica la web en GitHub Pages
(workflow `.github/workflows/ci-deploy.yml`). La primera vez hay que activar
**Settings → Pages → Source: GitHub Actions**.

## Fotos familiares

Copia las 9 fotos en `assets/images/family/` (nombres en
`lib/features/family_captcha/family_photos_config.dart`).
Regenerar audio: `dart run tool/gen_audio.dart`.
