# Hosting plan

## Recommended demo setup

- Keep the current Flutter + FastAPI code in one private GitHub repository.
- Publish the Flutter web build to Netlify as a static site.
- Run FastAPI as a separate Docker service on Railway.
- Keep SQLite for this college demo by attaching a persistent volume at `/app/data` and setting `DATABASE_URL=sqlite:////app/data/skillshare.db`. Run one API replica so startup migrations do not race. The Docker image reads the host's `PORT` value and defaults to port 8000 locally.
- Set the Flutter build-time `API_BASE_URL` to the public HTTPS API origin. The app otherwise falls back to localhost, which only works on the developer's machine.
- Set `CORS_ORIGINS` to the exact Netlify site origin. Keep the Razorpay key ID, key secret, and webhook secret in the backend host's environment variables. Use only the Razorpay test keys for the college demonstration.

Railway's published plan currently lists a $0 Free tier with $1 of monthly resource credit and 0.5 GB of volume storage; Hobby is $5/month and includes $5 of resource usage, with additional usage billed separately. Persistent volume storage is listed at $0.15/GB/month. Check the account's plan and estimated usage before creating the service. See [Railway pricing](https://docs.railway.com/pricing/plans) and [volume limits](https://docs.railway.com/volumes/reference).

## Frontend release

Build the Flutter web app with the real API URL compiled into it:

```sh
flutter pub get
flutter build web --release --dart-define=API_BASE_URL=https://YOUR-API-HOST
```

Publish `build/web` to Netlify. For repeatable deploys from GitHub Actions, store the API URL as a repository variable and the Netlify site ID and deploy token as repository secrets; never commit those values. The build should run only after the backend HTTPS origin and its CORS allowlist are set.

## Backend release

Deploy `backend/Dockerfile` from the `backend` directory. Configure the persistent volume at `/app/data` and the variables below in the hosting dashboard:

```dotenv
DATABASE_URL=sqlite:////app/data/skillshare.db
CORS_ORIGINS=https://YOUR-SITE.netlify.app
RAZORPAY_KEY_ID=rzp_test_...
RAZORPAY_KEY_SECRET=...
RAZORPAY_WEBHOOK_SECRET=...
SESSION_DAYS=7
```

Use the platform's generated HTTPS domain for Razorpay's test webhook URL:
`https://YOUR-API-HOST/api/payments/webhook`.

For a larger or multi-replica deployment, migrate to PostgreSQL instead of sharing a SQLite file. The app already uses SQLAlchemy/Alembic and includes the PostgreSQL driver, but switching `DATABASE_URL` does not copy the local SQLite data; migrate or seed data separately. Back up the persistent SQLite file before changing hosts or storage.

## Release checks

1. Confirm `GET /health` reports a healthy database and `GET /api/state` reports payment configuration without exposing any secret values.
2. Open the Netlify URL on a phone and verify sign-in, course discovery, offline samples, and membership checkout can reach the API.
3. Complete a Razorpay test payment and confirm the backend verifies it before activating membership.
4. Restart or redeploy the API, then verify the account and captured payment still exist.
