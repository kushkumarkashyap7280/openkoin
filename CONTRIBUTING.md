# Contributing to OpenKoin

Thank you for helping make **OpenKoin** calmer, simpler, and 100% offline-first!

## Core Principles
1. **100% Offline-First:** Never add analytics, cloud accounts, or mandatory network calls. The only optional network action is the user-triggered In-App Update check/download (`dio`).
2. **Everyday Simplicity:** Keep UI copy plain, readable, and self-explanatory.
3. **Privacy First:** Keep receipts and documents strictly in private app storage (`openkoin_vault/`).
4. **Tests Required:** Every bug fix or new feature should include unit/widget tests.

## Local Setup
```bash
git clone https://github.com/kushkumarkashyap7280/openkoin.git
cd openkoin
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
```

## Making a Change
1. Create a feature branch (`git checkout -b feat/short-name`).
2. Keep business logic inside `lib/domain/` so it stays decoupled and unit-testable.
3. Run `flutter analyze` (zero issues) and `flutter test` (all passing).
4. Use clear Conventional Commits (`feat:`, `fix:`, `docs:`, `test:`, `chore:`).
5. Open a Pull Request against `main`.

## Versioning & Release Notes
- Single source of truth: `pubspec.yaml` (`version: X.Y.Z+BUILD`).
- Every version bump **must** add a new `versions/vX.Y.Z.md` file (never overwrite past files) and update `README.md`.
- Pushing a `v*` tag triggers GitHub Actions to run tests, build `openkoin-vX.Y.Z+BUILD.apk`, and publish a GitHub Release.
