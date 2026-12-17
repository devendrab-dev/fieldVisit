# Field visits

A small offline-first Flutter app for logging shop visits. Visits are written to Hive before upload, so the list remains available after app restarts and during network outages.

The code stays in small layers: `domain/` contains the visit and repository contract, `data/` contains the Hive/network repository, `app/` contains Riverpod state and startup wiring, and `ui/` contains screens and widgets.

## Run

```sh
flutter pub get
flutter run
```

The app uses Riverpod 3 for visit and sync state, `hive_ce` for local records, and stores picked photos under the app documents directory in `visit_photos/`. iOS camera and photo library usage descriptions and Android internet permission are included in the platform configuration.

## Sync behavior

New visits upload as `multipart/form-data` when a network is available. Pending visits are checked at startup and when connectivity returns. A failed upload is not retried on a timer: transient failures retry after connectivity returns or when the user taps Sync now, and the visit row offers a manual retry. Client errors are not retried automatically. Uploads include the visit's stable `Idempotency-Key`. Photos are attached only when the saved file still exists; the local copy remains available for display and future retries. Visits left in `syncing` after an interrupted process are picked up on the next app launch.

The default demo endpoint is `https://httpbin.org/post`. To point the app at a backend, pass a compile-time URL:

```sh
flutter run --dart-define=VISIT_UPLOAD_URL=https://your-host.example/visits
```

The endpoint should accept the visit fields and optional `photo` multipart field and honor `Idempotency-Key`. A production version should add authentication, server-side idempotency, upload limits, and focused tests for recovery and retry behavior.

## Next

I would add tests around Hive migration/fallback behavior and sync retry scheduling, then replace the demo endpoint with the field service's authenticated API.
