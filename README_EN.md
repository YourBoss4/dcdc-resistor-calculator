# DCDC Designer

Multi-platform tool for DCDC divider resistors, component decomposition, K-ratio design, and reverse resistor lookup.

The Flutter app is fully bilingual (Simplified Chinese / English). Language switch: sidebar footer on desktop, title-bar icon on mobile. Three modes: Follow system, 简体中文, English. The preference persists across restarts.

## Quick start

### Main app: Flutter (`flutter_app/`)

One codebase produces the macOS desktop app and the Android APK. It has the most complete feature set: vintage-radio UI, 3D piano keys, sortable result tables, persisted mobile inputs, bilingual switching, and 43 automated tests.

```bash
cd flutter_app
flutter run -d macos
./build_install.sh release
flutter test
```

Current version `1.2.0+3` (bilingual). Release signing keys are not in the repository; they are backed up on NAS under `Backups/HW_clac_签名备份/`.

### Python CLI and GUI

```bash
/opt/homebrew/bin/python3.12 py_client/gui.py
python3 py_client/cli.py verify
```

Python client (tkinter GUI + CLI) is the lightweight backup entry. The GUI has five tabs: DCDC divider, component decomposition, K ratio, reverse cost-down, and help. The Python client UI is Chinese only; see the Flutter app for bilingual UI.

### Web and miniprogram

- Web: open `web/index.html` directly (V4, with four algorithm fixes). Bilingual UI with a language switch, defaulting to the browser locale.
- WeChat miniprogram: import `miniprogram/` with WeChat DevTools. UI is Chinese only.

## Repository layout

| Path | Purpose |
|------|---------|
| `flutter_app/` | Main Flutter app (macOS desktop + Android APK), bilingual |
| `flutter_app/lib/l10n/` | 359 localized strings, generated `S` class, `context.l10n` extension |
| `core/` | Python algorithm source and inventory data (cross-platform reference) |
| `py_client/` | Python tkinter GUI + CLI |
| `web/index.html` | Web version (V4, authoritative web implementation) |
| `miniprogram/` | WeChat miniprogram source; `utils/calc.js` is the algorithm source of truth |
| `docs/` | Design decisions, requirements, release notes, handoff notes |
| `tests/` | Unit tests, cross-platform comparison scripts, four-level gate |

## Algorithm baseline

The authoritative algorithm source is `miniprogram/utils/calc.js`. `core/dcdc_core.py`, `web/index.html`, and `flutter_app/lib/logic/dcdc_core.dart` are ported implementations. Four-end comparison is automated in `tests/gate.sh` with zero differences across 22 cases.

Changing the algorithm requires updating all four ends and running the gate. The Flutter localization work did not change algorithm behavior.

## Testing

```bash
bash tests/gate.sh              # Python unit tests, cross-platform comparison, four-level comparison
bash tests/gate.sh --flutter    # Adds 43 Flutter tests (interaction, full click walkthrough, bilingual smoke)
```

Flutter test suite: 40 Chinese baseline tests (locale pinned to zh) plus 3 English/locale-switch smoke tests in `test/l10n_en_test.dart`.

## Known limitations

- Flutter and web have bilingual interfaces. The Python client and miniprogram have Chinese-only interfaces; they are backup entry points.
- Release signing keys and large APK backups are stored outside the repository on NAS.
- The Flutter localization uses `flutter gen-l10n`; after editing ARB files, regenerate with `flutter gen-l10n`.

## Maintenance notes

1. Algorithm changes start in `miniprogram/utils/calc.js`, then sync Python, web, and Flutter, and run `tests/gate.sh`.
2. Localized strings live in `flutter_app/lib/l10n/app_zh.arb` and `app_en.arb`. The batch source files are temporary and not tracked.
3. Do not commit signing keys, build artifacts, or `_archive/`.
4. Release backup procedure is documented in the Chinese README and `docs/发布说明.md`.
