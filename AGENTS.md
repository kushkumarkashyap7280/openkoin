# Project Rules & Release Guidelines

These rules govern development, testing, versioning, documentation, and CI/CD for this **100% Offline Expense Management App**.

## 1. Core Product Principles
- **100% Offline-First:** Zero mandatory internet calls, cloud logins, or external analytics. All data (transactions, budgets, people ledger, attachments) stays on-device in local storage. The **only optional network call** allowed is the user-triggered **In-App Update** check & APK download (`dio` + `retrofit`) from the sidebar.
- **Privacy & Security:** Support local PIN/biometric app lock and keep attached documents in private app storage.
- **Strict Excel Format:** Export and import must follow a single documented `.xlsx` template schema with header validation, row-level error reporting, duplicate detection, and Merge/Replace options.
- **Insights Included:** Always maintain accurate analytics (monthly target vs. spend, safe-to-spend daily limit, category breakdown, payment mode split, month-over-month trends).

## 2. Versioning Rules (Semantic Versioning)
- Single source of truth for app version: `pubspec.yaml` (`version: X.Y.Z+BUILD`).
  - `MAJOR` (`X`): Breaking data/schema/Excel format changes or major redesigns.
  - `MINOR` (`Y`): New user-facing features (backwards compatible).
  - `PATCH` (`Z`): Bug fixes, performance tweaks, minor UI polish.
  - `BUILD`: Strictly incremented integer on every release/APK build (also baked into the APK filename, e.g., `openkoin-v1.2.0+5.apk`).
- Every release must have a corresponding git tag: `vX.Y.Z`.

## 3. Version Folder & Release Notes (`versions/`)
- Every version update **MUST** create a dedicated markdown file inside `versions/`:
  - Path: `versions/vX.Y.Z.md` (e.g., `versions/v1.0.0.md`, `versions/v1.1.0.md`).
- Each file must include:
  - Version number, build number, and release date
  - APK artifact name
  - Categorized changes (`Added`, `Changed`, `Fixed`, `Removed`)
  - Test & CI verification summary
  - Upgrade / migration notes (if DB or Excel schema changed)
- Never overwrite or delete previous `versions/v*.md` files.

## 4. `README.md` Always Reflects Latest Version
- On every release build, `README.md` **MUST** display:
  - Latest version badge / text (`vX.Y.Z (build N)`)
  - Release date
  - Link to the latest release note (`versions/vX.Y.Z.md`)
  - Link to the `versions/` directory for full release history (keep the main README clean without listing every old version)

## 5. CI/CD Pipeline Requirements
On pushes / pull requests to `main` that modify **app files** (`lib/`, `test/`, `android/`, `assets/`, `pubspec.*`, `analysis_options.yaml`, `.github/workflows/ci.yml`):
1. **Static Analysis:** `flutter analyze` (must pass with zero errors).
2. **Automated Tests:** `flutter test` (unit + widget tests must pass).

Docs-only, `README.md`, `versions/`, and `docs/` website commits skip Flutter tests. Only app releases tagged `v*` (or manual dispatch) build and publish a new APK.

Every release / version bump (tag `v*` or manual release workflow):
1. Verify version matches `pubspec.yaml` and `versions/vX.Y.Z.md` exists.
2. Run `flutter analyze` and `flutter test`.
3. Build release Android APK (`flutter build apk --release`).
4. Rename Android APK with explicit version and build number: `openkoin-vX.Y.Z+BUILD.apk`.
5. Update `README.md` with the latest version and link to `versions/vX.Y.Z.md`.
6. Publish GitHub Release with the versioned APK attached and release notes sourced from `versions/vX.Y.Z.md`.

## 6. Code & Testing Standards
- Keep business logic decoupled from UI widgets so calculations (budget split, daily limit, ledger balances, Excel parsing/validation) are thoroughly unit-tested.
- Every new feature or bug fix must include corresponding unit/widget tests before merging.
- Use clear, structured commits (Conventional Commits recommended: `feat:`, `fix:`, `chore:`, `docs:`, `test:`).

## 7. Device Preview Rule (No Emulator)
- **Physical Device Only:** Never launch, create, or run the app on an Android emulator.
- **If No Device Is Connected:** Inform the user to connect their physical Android phone (USB or wireless ADB after all phases complete):
  ```bash
  # Enable Wireless Debugging on Android (Developer Options), then:
  adb pair <phone-ip>:<pair-port>
  adb connect <phone-ip>:<connect-port>
  adb devices
  ```
- Automated unit and widget tests (`flutter test`) do not require a physical device and must run after every phase.
