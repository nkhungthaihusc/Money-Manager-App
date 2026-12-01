# money_manager_app

Sổ Thu Chi là ứng dụng Flutter để ghi giao dịch và theo dõi số dư cá nhân.

Xem [Hướng dẫn sử dụng](docs/huong-dan-su-dung.md) hoặc mở **Cài đặt → Hướng dẫn sử dụng** trong app.

## Source layout

- `lib/main.dart` initializes Flutter and starts the app.
- `lib/app/` owns the root widget, tab navigation, and shared application state.
- `lib/features/` contains overview, transactions, reports, and settings.
  Transaction screens and widgets live together under `transactions/`.
- `lib/shared/` contains the theme and VND formatting used across features.

## Local data

The app stores transactions, custom categories, and the initial balance in the
Hive `budget` box. Android and iOS use the app's documents directory. Flutter
Web uses browser storage for the current origin.

A fresh installation starts with an empty transaction list, a zero balance,
and the built-in categories. Normal app restarts keep saved data. Clearing app
or browser site data removes the local database.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
