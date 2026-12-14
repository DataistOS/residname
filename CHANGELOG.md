# Changelog

## [0.2.2] - 2026-12-14

### Added
- Added the Archify architecture build pipeline (`docs/architecture/archify/archify-build.sh`) to validate and deliver architecture JSON views into HTML artifacts and generate `index.html`.
- Added five validated Archify architecture views for `residname`: `01-context`, `02-structure`, `03-flows`, `04-states`, and `residname`.
- Added Google-style English comments across `archify-build.sh` without altering pipeline behavior.

## [0.2.1] - 2026-12-14

### Added
- Unified product search and barcode lookup input in `MainScreen` supporting name and barcode matching with instant quantity selection before adding to an invoice.
- Line-item quantity increment/decrement controls, item removal, and dynamic total recalculation in the active invoice cart.
- Real-time contact filtering by name or phone number alongside the `daftarche` contact selector.
- Expandable invoice cards in `HistoryScreen` showing resolved contact labels, summary sales metrics, search filtering, and item-level breakdowns (`quantity × unit price` and line totals).

### Changed
- Improved `UpupaService.getProductByBarcode` to match barcodes reliably across fetched products with a fallback to server-side barcode filtering.
- Updated `HistoryScreen` styling and RTL layout, replacing deprecated `withOpacity` calls with `withValues`.

## [0.2.0] - 2026-12-07

### Added
- Added `UpupaService` (`lib/services/upupa_service.dart`) to interact with the local Upupa backend (`products` and `residname` collections) via `upupa_dart`.
- Added `PosOrderModel` and `Product.fromRecord` in `lib/models/product_model.dart` to map Upupa records.
- Added `CONTRIBUTING.md` and `LICENSE`.
- Updated `README.md` with project overview, setup steps, architecture, and roadmap.

### Changed
- Migrated backend integration from PocketBase to local `upupa_dart` (`../upupa/upupa_dart`) in `pubspec.yaml` and `pubspec.lock`.
- Updated `lib/main.dart` to launch `ResidnameApp` directly into `MainScreen`.
- Updated `lib/main_screen.dart` and `lib/screens/history_screen.dart` to use `UpupaService` and `PosOrderModel`.
- Updated `test/widget_test.dart` for `ResidnameApp` and `flutter_dotenv` test setup.
- Bumped application version to `0.2.0` (`VERSION`).

### Removed
- Removed `lib/login_screen.dart` as authentication login screen is no longer required.
- Removed legacy `lib/services/pocketbase_service.dart`.
- 
## [0.1.1] - 2026-08-20

### Added
- Added brand new application launcher icons (`logo.png`) for enhanced visual identity.

### Changed
- Updated app launcher configuration across all platforms (Android mipmaps, iOS AppIcon assets, Web favicons and manifest icons).
- Bumped project version to `0.1.1` in configuration files.

### Fixed
- Improved cross-platform asset consistency and launcher icon rendering on mobile and web builds.

## [0.1.0] - 2026-07-

### Added
- Initial project scaffold with Flutter directory structure.
- PocketBase integration with `AsyncAuthStore` for token persistence.
- `PocketBaseService` implementation including login, product search, and order creation.
- Security configurations: `.gitignore` to protect sensitive files (`.env`, `local.properties`).
- Basic models and screens for authentication and POS operations.