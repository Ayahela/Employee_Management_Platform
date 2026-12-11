# EMS Flutter – Clean Architecture

The app is organized **feature-first**. Each feature owns its screens, domain rules/contracts, and persistence implementation. Shared UI components live in `shared/`; app-wide infrastructure (Turso transport, configuration, navigation, theme, and session state) lives in `core/`.

## Dependency direction

```text
Presentation  ───────► Domain
                         ▲
                         │ implements contracts
Data ────────────────────┘
 │
 └────► Core (Turso HTTP client / infrastructure)

app/di wires concrete data implementations to domain contracts.
```

Rules enforced in the source layout:

- Domain does not import Flutter UI, data implementations, or presentation.
- Presentation does not import concrete data repositories and does not execute SQL.
- SQL stays in `data/repositories`; row mapping stays in `data/mappers`.
- `EmsDb` is the shared HTTP transport only. Each feature owns its SQL and business-level repository API.

## Project layout

```text
lib/
├── app/
│   └── di/app_services.dart
├── core/
│   ├── config/          # Turso URL/token configuration
│   ├── network/         # shared EmsDb HTTP SQL client
│   ├── navigation/
│   ├── state/
│   ├── theme/
│   ├── utils/
│   └── session.dart
├── features/
│   ├── auth/            # login, get current employee
│   ├── attendance/      # check-in/out, history, absences, holidays
│   ├── dashboard/       # employee dashboard queries and screen
│   ├── documents/       # employee documents
│   ├── employee/        # profile updates, settings, org structure
│   ├── holidays/        # holidays UI
│   ├── leave/           # leave balances and request workflow
│   ├── notifications/   # notification model, repository, local UI gateway
│   ├── payroll/         # salaries, bonus/deduction details, payslips
│   └── performance/     # goals, evaluations, ratings, feedback, plans
└── shared/
    └── presentation/widgets/  # reusable visual components
```

A normal feature follows this layout:

```text
features/<feature>/
├── data/
│   ├── mappers/             # database row -> domain entity
│   └── repositories/        # SQL and repository implementation
├── domain/
│   ├── entities/            # plain Dart business objects
│   ├── repositories/        # abstract contracts
│   └── usecases/            # actions used by the UI
└── presentation/
    ├── pages/               # feature screens
    ├── widgets/             # feature-only widgets
    └── services/            # UI/platform services
```

## Where to make changes

- Screen or UI: `features/<feature>/presentation/`.
- Business action: `features/<feature>/domain/usecases/`.
- Entity: `features/<feature>/domain/entities/`.
- Repository interface: `features/<feature>/domain/repositories/`.
- SQL: `features/<feature>/data/repositories/`.
- Turso row mapping: `features/<feature>/data/mappers/`.
- Shared buttons/cards/backgrounds: `shared/presentation/widgets/`.
- Shared Turso HTTP request/response handling: `core/network/ems_db.dart`.
- Wiring concrete implementations: `app/di/app_services.dart`.

## Turso boundary

`EmsDb` only sends SQL statements and converts the HTTP response into row maps. Feature repositories own feature-specific queries; mapper classes convert those rows to domain entities. Authentication SQL and SHA-256 password comparison live in `features/auth/data/datasources/auth_remote_data_source.dart`. Database configuration remains in `core/config/db_config.dart`.

## Run and verify

Open the `EMS` folder (the one containing `pubspec.yaml`) in Android Studio, run `flutter pub get`, then run `lib/main.dart`. Before merging, run `flutter analyze` and smoke-test login, dashboard, attendance, leave, payroll, performance, documents, and notifications against the development Turso database.

The editing environment did not include the Flutter/Dart SDK, so this refactor was checked for import resolution and architecture boundaries here, but a Flutter analyzer/build could not be executed in this environment.
