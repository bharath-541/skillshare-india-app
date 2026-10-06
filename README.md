# Skillshare India — Flutter + Python FastAPI

ITM Skills University · B.Tech CSE & AI 2024–28 · Semester V cross-platform case study.

A mobile-first creative learning app with account-backed progress, projects, peer feedback, workshop bookings, teacher drafts/publishing, team access and **Razorpay test checkout**.

## Run the complete project

Start the backend from the project root:

```sh
./scripts/run_backend.sh
```

In another terminal:

```sh
flutter pub get
flutter run -d chrome --web-port 5080 --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

For a release web preview, use `./scripts/run_web.sh` instead. API documentation: http://127.0.0.1:8000/docs. Web preview: http://127.0.0.1:5080.

### Mobile demo

```sh
# Android emulator: the default API URL is http://10.0.2.2:8000
flutter run -d YOUR_ANDROID_DEVICE_ID

# Physical Android phone on the same Wi-Fi:
flutter run -d YOUR_PHONE_ID --dart-define=API_BASE_URL=http://YOUR_MAC_LAN_IP:8000
```

The backend listens on `0.0.0.0`. Debug Android builds allow local HTTP; release builds should use an HTTPS backend. Do not use `127.0.0.1` for a backend hosted on your Mac when running on a physical phone. iOS/macOS require complete Xcode setup; an HTTPS API is recommended on iOS. For a physical mobile-browser demo, use HTTPS hosting: browser secure storage and video CacheStorage require a secure context (localhost works for desktop testing).

The UI uses bottom navigation and a More sheet on phones, single-column course cards, touch-sized controls, scrollable dialogs and compact membership cards. Screens are checked at 320 and 390 pixels wide; desktop navigation remains available.

## Demo walkthrough

1. **Sign in → Create account.** No accounts are preseeded.
2. **Discover.** Search/filter classes, preview a video, save a class.
3. **Membership.** Start your seven-day trial or try a Razorpay test payment after adding keys. A paid plan activates only after server verification.
4. **Learn.** Enroll, play chapters, mark one complete and reopen the app to see your saved progress.
5. **Downloads.** Download the class’s first video sample and play the stored file. Files stay on the device; learning activity belongs to your account.
6. **Projects.** Submit text and an optional image. Sign in with a second account to like/comment and demonstrate shared feedback.
7. **Workshops.** Book/cancel a seat; available capacity is stored on the server. The workshop room remains a labelled local interaction preview.
8. **Teach.** Create a draft with an optional hosted HTTPS chapter video. A chapter is required to publish. Published classes appear in Discover; analytics count actual app activity.
9. **Team.** Verify a Team test payment, then add up to four other registered creators. Those accounts receive shared access while the owner’s Team membership is active.

## Free courses hosted by other providers

Discover includes nine official free courses and tutorial series from Canva Design School, The Open University’s OpenLearn, HubSpot Academy and Adobe Learn. Course pages show the provider’s URL and open the provider’s own player/site; the videos are not copied into this app. OpenLearn offers course downloads on some pages, so use those provider-provided files for offline reading where available. Skillshare’s offline manager only caches videos hosted for this app (the bundled courses currently use a short sample clip).

## Razorpay setup

Add your **test** key ID and secret to `backend/.env` locally and restart the backend. The secret must never be put in Dart or committed. No keys are included. Checkout is implemented for Android, iOS and web; native desktop checkout is not supported by the Razorpay Flutter plugin.

The detailed setup, webhook configuration, database choices, endpoint map and payment demo procedure are in [backend/README.md](backend/README.md).

This version demonstrates one-time payments for fixed membership periods, rather than automatic subscriptions. Test payments do not move real money. Without account test keys, the app shows that checkout needs configuration and refuses paid activation. Automated tests use mocked provider responses; the configured local demo has also completed an end-to-end Monthly Test Checkout.

## SQL or NoSQL?

Both are possible. **SQL is the recommended fit** for accounts, enrollments, chapter completion, payments, reviews and seat limits. SQLite runs locally now; PostgreSQL configuration and Docker Compose are included for deployment. Course/chapter metadata can still use JSON inside SQL. Changing to PostgreSQL creates a new database; it does not automatically migrate SQLite data.

## App structure

Adapted from the supplied layered reference:

```text
lib/
  models/          # Course, project, workshop models
  services/        # HTTP API, encrypted session storage, Razorpay, offline files, action handling
  providers/       # ChangeNotifier app provider and synchronized account state
  screens/
    auth/          # Account/sign-in/sign-up dialog
    learner/       # Discovery, player, learning, projects, downloads, workshops
    creator/       # Teacher dashboard and draft form
    membership/    # Plans, receipts and team management
  widgets/         # App shell and shared visual components
  config/          # Theme
  utils/           # Bundled fallback catalog for local/offline presentation
  main.dart
backend/
  src/{config,models,controllers,routes,middlewares,utils}/
  migrations/
  tests/
  server.py
```

The provider waits for server responses before changing account activity. UI failures are visible and do not show a false success. Session tokens use Flutter Secure Storage; the server stores only hashed session tokens. Local preferences cache presentation state and download metadata. The normal application always uses FastAPI; `localOnly` exists only for isolated Flutter tests.

## Validation

```sh
flutter analyze
flutter test
flutter build web --release --no-wasm-dry-run
flutter build apk --debug
cd backend
.venv/bin/python -m pytest -q
.venv/bin/ruff check src tests server.py
```

The API tests cover account isolation, trial expiry, progress persistence, shared feedback, image validation, concurrent bookings, creator ownership, payment signatures/capture/amount checks, webhook replay/reconciliation, and team entitlements. Flutter tests cover responsive layout and local component interactions. Browser checks exercise the integrated mobile flow.

## Content and service limits

The six fictional teacher-led classes and instructor bios are example content; their chapters use a short Flutter sample clip. Nine additional free courses/tutorial series link to official provider pages for real course material. Real user-created classes can point to hosted chapter videos. Meetings, email delivery, full video upload/transcoding, password recovery, moderation and production refund handling need additional services. Project images are stored in SQL in this version; videos are hosted URLs and device caches.

See [docs/DESIGN.md](docs/DESIGN.md) for the original visual reference and [docs/CASE_STUDY.md](docs/CASE_STUDY.md) for the assignment mapping.
