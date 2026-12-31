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
- **Simple Daily Home:** See **Left Today** (with unpaid monthly bills set aside automatically), quick **`+ Got Money`** / **`− Spent`** buttons, and a tappable weekly status strip.
- **Fast Entry (`+`):** Cash & UPI buttons first, quick `+20/+50/+100/+200/+500/+1000` chips, optional math (`120+45`), date picker, and optional receipt photos/PDFs.
- **Plan Hub:** Custom categories (name + color, zero clutter), **Auto-Split** plans, **Savings Goals** (`+ Save Money`), and **Monthly Bills** with **Undo**.
- **People Ledger:** Track who owes you and who you owe with per-person entry history (`I Gave` / `I Took` / `Settled`) and copyable reminders.
- **App Lock:** Salted PBKDF2 password/PIN lock with cooldown protection, auto-lock timeout, and fingerprint/biometric unlock.
- **Sidebar Extras:** Spending Insights (Charts), Linked Receipts Vault, Multi-Sheet Excel (`.xlsx`) Import/Export, Offline `.zip` Backup, and optional GitHub Releases updater.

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
