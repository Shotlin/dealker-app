# Dealker App

Flutter customer app for the Dealker marketplace. Start with `CLAUDE.md`, `PROGRESS.md` and `docs/PLAN.md`.

```bash
cp .env.example .env && flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs
flutter run --dart-define-from-file=.env
```

Configuration is passed as public compile-time values; `.env` is no longer bundled into app artifacts.
