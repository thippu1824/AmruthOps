
# Repository Guidelines

## Project Structure & Module Organization

This repository is a Flutter application. App entry and startup wiring live in `lib/main.dart`. Shared infrastructure is grouped under `lib/core/` (API configuration, networking, routing, storage, and theme); feature code is organized by capability under `lib/features/` (currently authentication, with data, models, presentation, and providers subfolders). Reusable UI belongs in `lib/shared/widgets/`. Place image assets in `assets/images/` and declare any new asset directories in `pubspec.yaml`. Flutter platform runners are in `android/`, `ios/`, `web/`, `windows/`, `macos/`, and `linux/`; edit them only for platform-specific changes. Tests live in `test/`.

## Build, Test, and Development Commands

Run these from the repository root:

- `flutter pub get` resolves dependencies from `pubspec.yaml`.
- `flutter run` launches the app on a connected device or selected simulator.
- `flutter analyze` runs Dart and Flutter static analysis using `analysis_options.yaml` and `flutter_lints`.
- `flutter test` runs the test suite in `test/`.
- `flutter build <target>` creates a release build, for example `flutter build apk` or `flutter build web`.

## Coding Style & Naming Conventions

Follow the included `flutter_lints` rules and standard Dart formatting: two-space indentation, trailing commas for multiline argument lists, and formatted code via `dart format lib test`. Use `snake_case.dart` for filenames, `UpperCamelCase` for types, and `lowerCamelCase` for members and variables. Keep feature-specific behavior inside its feature directory and shared infrastructure inside `lib/core/` or `lib/shared/`.

## Testing Guidelines

Use `flutter_test` for unit and widget tests. Name test files `*_test.dart` and group related cases with descriptive `group` and `test` labels. Add or update tests for changed behavior, then run `flutter test` and `flutter analyze`. No coverage threshold is currently configured.

## Commit & Pull Request Guidelines

The available Git history contains only `first commit`, so no established commit convention can be inferred. Use concise imperative commit subjects that describe one change (for example, `Add login validation`). Pull requests should explain the user-visible change, summarize implementation decisions, link related issues when applicable, and include screenshots for UI changes. Note the checks you ran and any known follow-up work.

## Security & Configuration

Do not commit credentials, access tokens, or production secrets. Keep API endpoint settings in `lib/core/config/api_config.dart` and sensitive token handling in `lib/core/storage/token_storage.dart`; use environment-specific configuration for deployment values.
