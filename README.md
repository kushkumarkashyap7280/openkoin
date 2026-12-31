# OpenKoin

[![CI](https://github.com/kushkumarkashyap7280/openkoin/actions/workflows/ci.yml/badge.svg)](https://github.com/kushkumarkashyap7280/openkoin/actions/workflows/ci.yml)
[![Release APK](https://github.com/kushkumarkashyap7280/openkoin/actions/workflows/release.yml/badge.svg)](https://github.com/kushkumarkashyap7280/openkoin/releases)
[![License: MIT](https://img.shields.io/badge/License-MIT-A2ECC8.svg)](LICENSE)

An **open-source, offline-first** Android expense manager with Obsidian Pastel Dark Mode, daily budgets, people ledger, password & fingerprint app lock, LeetCode-style home-screen widgets, optional receipts, and Excel (`.xlsx`) import/export — built with **Flutter (Dart)**.

> **Latest Release:** [`v0.5.0 (build 2)`](versions/v0.5.0.md) — 2026-12-31 · [All release notes](versions/)  
> **Links:** [GitHub Releases](https://github.com/kushkumarkashyap7280/openkoin/releases) · [Website](https://kushkumarkashyap7280.github.io/openkoin/)

## Screenshots

| Home | Fast Entry | Plan | People | Summary | App Lock |
|:---:|:---:|:---:|:---:|:---:|:---:|
| ![Home](docs/screenshots/home.png) | ![Fast Entry](docs/screenshots/quick_add.png) | ![Plan](docs/screenshots/plan.png) | ![People](docs/screenshots/people.png) | ![Summary](docs/screenshots/stats.png) | ![App Lock](docs/screenshots/app_lock.png) |

## Features
- **Obsidian Pastel Dark & Light Modes:** Switch between **Light**, **Dark**, and **System** inside Settings. Tuned pastel cards and velvety dark glass surfaces keep every number legible day or night.
- **Simple Daily Home:** See **Left Today** (tap for exact math), quick **`+ Got Money`** / **`− Spent`** buttons, **1-tap Quick Repeat**, a **Repeat** button on recent entries, and a weekly strip that starts from today (no fake ticks on past days).
- **LeetCode-Style Home-Screen Widgets (Percentage-Only):**
  - **OpenKoin Today (`4×2`):** `% left / over`, daily progress bar, concentric 3-ring gauge, streak, and 7-day habit strip.
  - **OpenKoin Progress (`4×3`):** `on-track / days` metric, concentric 3-ring gauge, **4-month aligned dot heatmap**, and `Good / Near / Over` summary.
  - Both default to Obsidian Dark, follow your theme, resize cleanly, and never store raw currency amounts in `SharedPreferences`.
- **Start From Today Onboarding:** Pick **Daily**, **Weekly**, or **Monthly** limits — or tap **Skip limit for now** and just track spending.
- **Fast Entry (`+`):** Cash & UPI buttons first, `+20/+50/+100/+200/+500/+1000` chips, simple math (`120+45`), date picker, and collapsible **`+ Add note or receipt`**.
- **Clean Settings Hub:** Calm summary rows (**Appearance**, **Budget**, **Currency**, **App Lock**, **Updates**) open focused slide-up sheets on tap — no cluttered open forms or blinking cursors.
- **Plan, People & Summary:** Custom categories, **Auto-Split** plans, **Savings Goals**, **Monthly Bills** with **Undo**, **People** ledger (`I Gave` / `I Took` / `Settled`), and full filters across **Transactions**, **Summary**, and **Receipts**.
- **Backup & Excel:** Unified **`.zip` Backup/Restore** (with manifest version check & zip-slip protection) and multi-sheet **Excel (`.xlsx`)** Import/Export.
- **App Lock & Smart Back Navigation:** Salted PBKDF2 password/PIN lock with cooldown, auto-lock timer, fingerprint unlock, optional in-app updates, and proper step-by-step Android Back navigation.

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
- [SECURITY.md](SECURITY.md) — Privacy & security reporting
- [LICENSE](LICENSE) — MIT License
- [versions/](versions/) — Full version history & release notes
- [AGENTS.md](AGENTS.md) — Engineering & release rules
