# HRMS Flutter

1. Open `turso_secrets.json` and replace `PASTE_YOUR_NEW_TURSO_TOKEN_HERE` with your rotated Turso auth token.
2. From this folder run:

```bash
flutter run -d chrome --dart-define-from-file=turso_secrets.json
```

The secrets file is ignored by Git. Do not commit or share it. A token embedded in a Flutter Web build can still be extracted from the browser; use only a restricted development token. See `README_TURSO_SETUP.md` for details.
