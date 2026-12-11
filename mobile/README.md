# tandem

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Backend API Configuration (`API_BASE_URL`)

Override the backend URL at build/run time with `--dart-define=API_BASE_URL=...`:

- **Android emulator** (default): `http://10.0.2.2:8000/api/v1`
- **iOS simulator**: `http://localhost:8000/api/v1`
- **Real phone (same LAN)**: `http://<machine-lan-ip>:8000/api/v1`
- **Hosted server (production)**: `https://<your-host>/api/v1`

Cleartext HTTP is allowed **only** in Android debug builds (`android/app/src/debug/AndroidManifest.xml`). Release builds require HTTPS. Access tokens are stored in `FlutterSecureStorage` (`SecureTokenStorage`), and no secrets are hard-coded in the app.
