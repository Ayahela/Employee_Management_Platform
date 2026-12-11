# EMS – Employee Management System

Flutter employee portal connected to Turso/libSQL.

## Architecture

The source uses feature-first Clean Architecture. See [ARCHITECTURE.md](ARCHITECTURE.md) for the dependency rules, feature layout, and where to add code.

- `lib/app/di/app_services.dart`: single dependency composition root.
- `lib/core/`: shared Turso client, config, navigation, theme, session, and utilities.
- `lib/features/<feature>/`: presentation, domain, and data layers per feature.
- `lib/shared/presentation/widgets/`: reusable UI components.

## Getting started

1. Open the `EMS` directory in Android Studio.
2. Run `flutter pub get`.
3. Select the Flutter run configuration and run `lib/main.dart`.
4. Run `flutter analyze` before committing changes.
