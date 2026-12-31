# OpenKoin

[![CI](https://github.com/kushkumarkashyap7280/openkoin/actions/workflows/ci.yml/badge.svg)](https://github.com/kushkumarkashyap7280/openkoin/actions/workflows/ci.yml)
[![Release APK](https://github.com/kushkumarkashyap7280/openkoin/actions/workflows/release.yml/badge.svg)](https://github.com/kushkumarkashyap7280/openkoin/releases)
[![License: MIT](https://img.shields.io/badge/License-MIT-A2ECC8.svg)](LICENSE)

An **open-source, 100% offline-first** Android expense manager with daily budgets, people ledger, password & fingerprint app lock, optional receipts, and Excel (`.xlsx`) import/export — built with **Flutter (Dart)**.

> **Status:** Early development — initial release  
> **Latest Release:** [`v0.0.1 (build 1)`](versions/v0.0.1.md) — 2026-12-31 · [All release notes](versions/)  
> **Links:** [GitHub Releases](https://github.com/kushkumarkashyap7280/openkoin/releases) · [Website](https://kushkumarkashyap7280.github.io/openkoin/)

## Screenshots

| Home | Fast Entry | Plan | People Ledger | Insights | App Lock |
|:---:|:---:|:---:|:---:|:---:|:---:|
| ![Home](docs/screenshots/home.png) | ![Fast Entry](docs/screenshots/quick_add.png) | ![Plan](docs/screenshots/plan.png) | ![People](docs/screenshots/people.png) | ![Insights](docs/screenshots/stats.png) | ![App Lock](docs/screenshots/app_lock.png) |

## Features
- **Simple Daily Home:** See **Left Today** (tap for exact breakdown math), quick **`+ Got Money`** / **`− Spent`** buttons, **1-tap Quick Repeat** for frequent expenses, a **Repeat** button on recent entries, and an honest tappable weekly strip with under-budget streak (no fake green ticks on empty days).
- **Android Home-Screen Widgets (Percentage-Only):** Two 100% offline widgets — **Daily Limit** (`% left` + status bar) and **Monthly Calendar** (color-coded `M–S` grid + summary) — never storing raw currency amounts in SharedPreferences.
- **Fast Entry (`+`):** Cash & UPI buttons first, quick `+20/+50/+100/+200/+500/+1000` chips with haptic feedback, optional math (`120+45`), date picker, and collapsible **`+ Add note or receipt`** section.
- **Full Filters & Drill-Down Everywhere:** Custom date range, category, payment mode, `With Receipt`, and sort in **All Transactions**; range filters + tap-for-details sheets in **Spending Insights**; search & status filters in **People Ledger**, **Receipt Vault**, **Goals**, and **Bills**.
- **Plan Hub:** Custom categories (zero forced defaults), **Auto-Split** plans, **Savings Goals** (`All / Active / Done`), and **Monthly Bills** (`All / Unpaid / Paid` + live unpaid total + **Undo**).
- **People Ledger:** Track who owes you and who you owe with per-person entry history (`I Gave` / `I Took` / `Settled`), search, clickable `Get`/`Owe` filters, and copyable reminders.
- **Data & Backup:** Unified `.zip` Backup/Restore (with `manifest.json` schema version check, zip-slip protection & determinate progress bar) and multi-sheet **Excel (`.xlsx`)** Import/Export.
- **App Lock & Settings:** Salted PBKDF2 password/PIN lock with cooldown protection, auto-lock timeout, fingerprint/biometric unlock, and optional **App Updates** inside Settings.

## Local Development
```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter build apk --release
```

## Documentation
- [CONTRIBUTING.md](CONTRIBUTING.md) — How to contribute
- [SECURITY.md](SECURITY.md) — Offline-first privacy & security reporting
- [LICENSE](LICENSE) — MIT License
- [versions/](versions/) — Full version history & release notes
- [AGENTS.md](AGENTS.md) — Engineering & release rules
