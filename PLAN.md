# OpenKoin — Offline Expense Management App Plan

A **100% offline-first** expense manager, monthly budget splitter, contact-based lend/borrow ledger, receipt vault, and Excel import/export app built with **Flutter (Dart)** targeting **Android** (`.apk`).

> **Goal:** Complete Phases 0–9 locally (committed to Git, **not pushed to GitHub yet**) to deliver our very first complete release: **`v1.0.0` (Build 1)**.

---

## Tech Stack (100% Offline)
- **Framework:** Flutter `3.47.x` / Dart `3.13.x` (Android-only `.apk` target)
- **Local Database:** `drift` + `drift_flutter` + `sqlite3_flutter_libs` (SQLite, on-device only — zero cloud dependency)
- **State Management:** `flutter_riverpod` (compile-safe, reactive with `drift` `.watch()` streams, easy to unit-test)
- **Charts / Insights:** `fl_chart`
- **Excel (`.xlsx`):** `excel` (on-device generation, validation, and parsing)
- **Contacts:** `flutter_contacts` + `permission_handler` (with manual fallback if permission denied)
- **Attachments / Vault:** `image_picker`, `file_picker`, `path_provider`, `archive` (`.zip` backup)
- **Security:** `local_auth` (biometrics) + local hashed PIN storage (`flutter_secure_storage`)
- **Notifications:** `flutter_local_notifications` (local recurring bill & due-date reminders)
- **Optional In-App Updater (User-Triggered Only):** `dio` + `retrofit` (latest release check & APK download with live progress bar) + `package_info_plus` + `open_filex` (Android installer handoff)

---

## Phase-by-Phase Roadmap (Leading to `v1.0.0`)

### Phase 0 — Foundation & Project Setup
- Initialize Flutter project for **Android** (`--platforms=android`, clean folder structure: `core/`, `data/`, `domain/`, `features/`, `shared/`).
- Set up local Git repo (no remote/GitHub push yet).
- Configure linting (`analysis_options.yaml`), themes (Light + Dark Material 3), and app routing.
- Set up initial `README.md`, `pubspec.yaml` (`version: 0.1.0+1`), and `versions/` release-note tracking.
- **Done when:** App launches cleanly on Android with theme switching, `flutter analyze` passes with 0 errors.

### Phase 1 — Onboarding, Currency & Local Database
- **Hybrid Currency Setup (No API):** Quick presets (`₹ INR`, `$ USD`, `€ EUR`, `£ GBP`, `AED`, `JPY`, etc.) **plus custom text input** for any symbol/code. Display-only — never calls exchange-rate APIs.
- Design local SQLite schema:
  - `settings` (currency symbol/code, month start day, theme, lock config)
  - `categories` (name, icon, color, monthly budget, allocation type: fixed/%, rollover flag)
  - `transactions` (type: expense/income/split, amount, currency, category, payment mode, date, note, recurring ID)
  - `people` (name, phone, imported contact flag)
  - `ledger_entries` (person ID, type: credit/debit/settlement, amount, due date, note, timestamp)
  - `attachments` (owner type & ID, local file path, mime type, size, warranty expiry date)
- Unit tests for database repositories & migrations.
- **Done when:** Users can complete onboarding, pick or type any currency, and persist/read data offline.

### Phase 2 — Monthly Budget Target & Smart Buckets
- Enter **monthly balance/income target** (e.g., `25,000`).
- Split target into **category buckets** (Travel, Daily Food, Mobile Recharge, Rent, Bills, Savings, Misc) using **fixed amounts or percentages** with live remaining-to-allocate indicator.
- Custom category CRUD (add/edit/archive, icon, color, monthly rollover toggle).
- **Safe-to-Spend Daily Limit** calculation engine (remaining budget ÷ remaining days in month).
- Budget warning thresholds (**80% warning**, **100% overspent**).
- Unit tests covering fixed/percentage splits, rollover math, and daily limit edge cases.
- **Done when:** Budget dashboard accurately reflects allocated vs. remaining vs. safe-to-spend per day.

### Phase 3 — Expense, Income & Recurring Bills
- **Quick-Add Transaction** sheet with **built-in calculator** inside amount input (e.g., `120+45+30`).
- Support Payment Modes (`Cash`, `UPI`, `Card`, `Bank`, custom) and notes.
- **Split Transactions** across multiple categories.
- **Recurring Bills & Reminders** (Mobile Recharge, Wi-Fi, Rent, Subscriptions) with due dates and one-tap **"Mark as Paid"**.
- Full search, multi-filter (category, date range, payment mode, amount), edit, and delete with **Undo**.
- Unit + widget tests for calculator parser, filters, and recurring roll-forward.
- **Done when:** All daily spending can be logged, searched, filtered, and deducted from budgets automatically.

### Phase 4 — People Ledger (Contacts: Lend / Borrow)
- Pick a person from **Android device contacts** (permission handling + graceful manual entry fallback).
- Track **Credit (You'll Get / Lent)** vs. **Debit (You Owe / Borrowed)** per person and net overall balance.
- **Partial settlements** (e.g., lent 2,000 -> received 800 -> remaining 1,200).
- **Due date & local reminders** + one-tap formatted share message (SMS / WhatsApp / clipboard).
- Full per-person transaction timeline.
- Unit tests for net balance, partial settlements, and edge cases.
- **Done when:** Contact balances and settlement history are 100% accurate and persisted offline.

### Phase 5 — Offline Document & Receipt Vault
- Attach photos (camera / gallery), screenshots, or PDFs to any expense or person ledger entry.
- Store compressed files in **private app documents directory** (never scattered in public storage).
- In-app viewer with zoom/pan and share/export option.
- **Receipt & Warranty Vault** screen to browse all attachments and optionally flag a **warranty expiry date**.
- **One-tap Full Offline Backup / Restore (`.zip`)** containing DB + Excel summary + attachments.
- Tests for file metadata linking, missing-file resilience, and backup manifest validation.
- **Done when:** Receipts/PDFs can be attached, previewed, backed up, and restored completely offline.

### Phase 6 — Strict Excel (`.xlsx`) Import & Export
- **Standardized Multi-Sheet Schema:**
  - `Summary`: Month, Currency, Monthly Target, Total Spent, Remaining, Category Breakdown
  - `Expenses`: `ID`, `Date`, `Type`, `Category`, `Amount` (plain number), `Currency`, `PaymentMode`, `Note`, `AttachmentFile`
  - `Budgets`: `Category`, `AllocationType`, `AllocationValue`, `Rollover`
  - `People_Ledger`: `ID`, `Date`, `PersonName`, `Phone`, `Type` (`CREDIT`/`DEBIT`/`SETTLEMENT`), `Amount` (plain number), `Currency`, `DueDate`, `Note`, `AttachmentFile`
- **Download Blank Template (`.xlsx`)** with exact headers and sample row.
- **Export** current month, custom date range, or all data.
- **Smart Import with Preview & Validation:** Header check, row-level error report, duplicate detection, and **Merge vs. Replace** option before writing to DB.
- Thorough unit tests for parser, header validation, numeric plain-amount rules, and duplicate handling.
- **Done when:** Round-trip export -> import produces identical data with zero loss or silent corruption.

### Phase 7 — Insights, Analytics & Dashboard Polish
- **Overview Dashboard:** Monthly target vs. spent ring, Safe-to-Spend card, top categories, upcoming bills, net People Ledger balance.
- **Visual Charts (`fl_chart`):**
  - Category breakdown donut chart
  - Daily / monthly spending trend bar chart
  - Payment mode split (`Cash` vs `UPI` vs `Card` vs `Bank`)
  - Month-over-month comparison insights (e.g., percentage change per category)
- Polish Dark & Light themes, empty states, micro-animations, and **Savings Goals** (separate from monthly spend).
- Widget tests for insights calculations and key dashboard states.
- **Done when:** All analytics numbers match raw DB totals and render smoothly on both platforms.

### Phase 8 — Optional In-App Updater (Progress Bar + Replace Install)
- **Sidebar Entry ("Check for Updates"):** Completely user-triggered — core app remains 100% offline with zero background tracking.
- **`retrofit` + `dio` Release Client:** Checks latest release metadata (e.g., GitHub Releases API once pushed later) and compares `version` + `buildNumber` against `package_info_plus`.
- **Glassy Update Modal & Live Loading Bar:**
  - Displays release version, size, and changelog summary from `versions/vX.Y.Z.md`.
  - Streams APK download via `dio` (`onReceiveProgress`) with a smooth progress bar (`%`, MB downloaded / total, Cancel button, retry on error).
- **One-Tap Install & Replace:**
  - Uses Android `FileProvider` + `REQUEST_INSTALL_PACKAGES` permission (via `open_filex`) to launch Android's package installer.
  - Because `applicationId` and signing key remain consistent across builds, Android **updates in-place** and preserves all local `drift` SQLite data and receipt attachments.
- Unit tests for semantic version + build-number comparison and download state machine (idle, checking, available, downloading, readyToInstall, error).
- **Done when:** Mocked release check + download progress + error/cancel states pass tests, and Android install intent configuration is verified.

### Phase 9 — Security, CI/CD, Testing & `v1.0.0` Release Prep
- **App Lock:** Optional PIN + Biometric (Android Fingerprint / Face Unlock).
- **Local CI/CD Scripts & GitHub Actions Workflows (ready for when you push later):**
  - PR/push workflow: `flutter analyze` + `flutter test`
  - Release workflow: version verification against `pubspec.yaml` & `versions/vX.Y.Z.md`, Android release APK build (`openkoin-vX.Y.Z+BUILD.apk`), auto-update `README.md` latest version table.
- Finalize `versions/v1.0.0.md` and update `README.md`.
- Build and verify **`v1.0.0` (Build 1)** release APK locally (**no GitHub push** until you decide).
- **Done when:** All tests pass, `flutter analyze` reports 0 errors, `v1.0.0` release APK is built, and all changes are committed locally.

---

## Platform Decision
- **Android-only (`.apk`)**: Direct offline APK builds (`openkoin-vX.Y.Z+BUILD.apk`) can be installed and shared freely with no developer fee or expiry.
- *(Note: Because the codebase is Flutter, iOS support could still be added later if an Apple Developer account is ever desired.)*
