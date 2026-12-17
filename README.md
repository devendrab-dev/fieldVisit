# Field visits

An offline-first Flutter app for field agents to record shop visits. The visit list shows today's shops and each visit's sync status.

## Run

[Download the Android APK](https://github.com/devendrab-dev/fieldVisit/releases/download/V1.0.0/app-release.apk)

```sh
flutter pub get
flutter run
```

Run the checks with:

```sh
flutter test
```

## Offline visits and photos

Visits are saved in `hive_ce` before upload and remain available after restarting the app. Each record keeps its sync status, attempt count, next retry time, and idempotency key. Older or incomplete Hive maps load with safe defaults.

Use **Take photo** or **Choose photo** on the visit form. The app copies the selected image into `visit_photos/` inside the application documents directory and stores the file path with the visit, not the image bytes. If the saved file is missing, it is skipped during upload and the UI shows a fallback.

The app includes the iOS camera and photo-library usage descriptions and Android internet permission.

## Sync

Visits upload as `multipart/form-data` with an `Idempotency-Key` header. The photo is attached only when its saved file still exists. Sync is attempted when the app starts, when connectivity returns, after logging a visit while online, or when the user taps **Sync now**. A failed visit can also be retried from its row.

Retryable network and server failures stay marked as failed and are eligible for a retry on a later sync trigger. Client errors are not retried automatically. The current app does not run a timed exponential-backoff retry; adding a capped backoff timer with jitter is a next step.

The demo endpoint is `https://httpbin.org/post`. Set `VISIT_UPLOAD_URL` at build time to use another endpoint:

```sh
flutter run --dart-define=VISIT_UPLOAD_URL=https://your-host.example/visits
```

The endpoint must accept the visit fields and optional `photo` multipart field and honor `Idempotency-Key`. The demo endpoint does not provide a production visit service or authentication.

## Structure

- `lib/domain/` contains the visit model and repository contract.
- `lib/data/` contains Hive storage, photo persistence, and HTTP upload in one repository.
- `lib/app/` wires dependencies and manages visit and sync state with Riverpod.
- `lib/ui/` contains the visit list and visit form.

## Next

I would add capped exponential backoff with jitter, then connect an authenticated field-service endpoint and add focused tests for sync failure and retry behavior.
