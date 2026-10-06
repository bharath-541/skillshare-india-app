# Skillshare India — FastAPI backend

Python 3.12, FastAPI, SQLAlchemy and Alembic. SQLite starts without any database installation. The same models and migrations support PostgreSQL through psycopg.

## Start locally

From the project root:

```sh
./scripts/run_backend.sh
```

The script creates a virtual environment and installs dependencies on first use. Swagger documentation: http://127.0.0.1:8000/docs. Database health: http://127.0.0.1:8000/health. Startup applies committed migrations and seeds six demo courses, nine official external free courses/tutorial series, and three workshops; no accounts or passwords are seeded.

The database persists at `backend/data/skillshare.db`. Stopping/restarting the API preserves accounts and activity. The seed workshop dates are fixed on the first run rather than silently moving on each restart.

## Razorpay test checkout

1. Create your Razorpay account and switch the Dashboard to **Test mode**.
2. Generate a test key pair. Edit **backend/.env** locally:

```dotenv
RAZORPAY_KEY_ID=rzp_test_your_key_id
RAZORPAY_KEY_SECRET=your_test_secret
RAZORPAY_WEBHOOK_SECRET=your_separate_webhook_secret
```

3. Restart the backend. Register/sign in in Flutter, open **More → Membership**, then choose a plan. Android/iOS use the Razorpay Flutter SDK; web uses Standard Checkout loaded only when a payment starts.
4. For a successful Indian card test, use Visa **4100 2800 0000 1007**, any future expiry and random CVV. Enter any 4–10 digit OTP in the mock bank step to succeed; fewer than 4 digits simulates failure. Razorpay also documents `success@razorpay` and `failure@razorpay` for UPI tests. Transactions are simulated and no real money moves. Never enter real card details for this demo. See [Razorpay’s official test card guide](https://razorpay.com/docs/payments/payments/test-card-details/) for current methods.
5. A successful payment is verified by the backend against Razorpay and the stored order before membership activates. The Membership screen shows the active plan, expiry date, captured payment, Razorpay payment ID and order ID. If the checkout callback is interrupted, use **Check payment status** against the stored order.

For an end-to-end webhook demonstration, expose the backend through your chosen HTTPS tunnel and configure `https://your-host/api/payments/webhook` in the Razorpay **Test** dashboard. Subscribe to `payment.captured`, `payment.failed`, and `order.paid`; use the separate webhook secret above. Localhost is not reachable from Razorpay’s servers. The callback and reconciliation flows work locally without a tunnel.

Only `rzp_test_` keys may create payment orders. Amounts are defined on the server: Monthly 79,900 paise, Annual 499,900 paise, Team 299,900 paise. Checkout receives the public key ID, order ID and amount; the key secret stays on the backend. Verification uses the stored order, HMAC-SHA256 signature, authenticated owner, and a Razorpay API fetch confirming order, amount, INR currency and captured status. Duplicate callbacks/webhooks do not extend membership twice.

This demo uses **one-time Orders**, not Razorpay Subscriptions. Monthly/Team payments buy 30 days; Annual buys 365 days. Renewing the same active plan extends its expiry; switching plans starts a new period. No automatic renewal or recurring mandate is created. Refund administration and automatic refund-driven entitlement revocation are outside this version; the capture verification refuses already refunded payments.

Without test keys, checkout returns a clear 503 and grants no paid access. Automated payment tests use a provider fixture; they complement, but do not replace, an end-to-end Razorpay Test Checkout.

## Database choice

SQL is recommended because enrollments, progress, likes, bookings, payments and team seats need relationships, uniqueness constraints and transactions. Flexible lesson/catalog fields use SQL JSON columns. A NoSQL database can support the same app, but would require redesigning these relationships and transaction boundaries; it is not an interchangeable connection-string change.

For PostgreSQL, create a database and set:

```dotenv
DATABASE_URL=postgresql+psycopg://skillshare:YOUR_PASSWORD@localhost:5432/skillshare
```

Use localhost for local PostgreSQL or an SSH tunnel. Restart the backend; migrations create the schema. Switching database engines does not copy existing SQLite records.

Optional Docker setup: add `POSTGRES_PASSWORD` to `backend/.env` using a URL-safe password, stop the local API on port 8000, then run:

```sh
docker compose --env-file backend/.env up --build
```

In Compose, the API uses `db` because both services share the container network; PostgreSQL is exposed only on localhost. The database uses a named persistent volume. Never run `down -v` unless you intend to erase it.

## Structure

```text
backend/
  src/
    config/database.py          # Settings, engine and request-scoped sessions
    models/orm.py               # Relational database entities
    models/schemas.py           # Validated request bodies
    controllers/                # Auth, courses, community, workshops, teams, creator, payments
    routes/                     # FastAPI route definitions and API tags
    middlewares/auth.py         # Session authentication and request throttling
    middlewares/body_limit.py   # Enforced 1 MB body limit
    utils/                      # Access rules and catalog seeds
    app.py                      # ASGI application and startup
  migrations/                   # Versioned Alembic schema migrations
  tests/                        # Isolated API, access and payment tests
  .env.example
  requirements.txt
  server.py
```

## API map

| Group | Endpoints |
|---|---|
| Accounts | `POST /api/auth/register`, `/login`, `/logout` |
| Discovery / sync | `GET /api/courses`, `GET /api/state` |
| Learning | `PUT/DELETE /api/courses/{id}/saved`, `PUT .../enrollment`, `PUT .../chapters/{index}/completion` |
| Community | `POST /api/projects`, `PUT/DELETE /api/projects/{id}/like`, `POST .../comments`, `GET .../image` |
| Workshops | `PUT/DELETE /api/workshops/{id}/booking` |
| Membership | `POST /api/membership/trial`, `POST/DELETE /api/team/members[/{email}]` |
| Creator | `POST /api/teacher/courses`, `GET/PUT .../{id}`, `POST .../{id}/publish`, `GET .../analytics` |
| Payments | `POST /api/payments/orders`, `/verify`, `/orders/{id}/reconcile`, `/webhook`, `GET .../history` |

Register/login returns a bearer token. Send `Authorization: Bearer <token>` on private routes. Sessions expire after seven days and are revoked on logout; only token hashes are stored in SQL. Passwords are hashed with Argon2. Trial creation is an atomic once-per-account update. Booking capacity updates and team seat allocation run in transactions. A team member must have a registered account; adding a seat grants shared access without sending email.

Project images are validated on the server (PNG/JPEG/WebP, 500 KB, 16 megapixels). They are stored in SQL for this project, served separately from the sync response, and loaded on demand by Flutter. The gallery sync is limited to the latest 50 projects. Large deployments should use object storage, pagination, CDN video delivery, HTTPS, verified-email/password recovery, moderation, a shared rate limiter, and managed database backups. The sample-video and creator-course URLs are public hosted media; DRM/signed video access is not implemented. Nine seeded free courses/tutorial series link to official Canva Design School, OpenLearn, HubSpot Academy, and Adobe Learn pages. Their video players remain on those providers’ sites, and this app does not download or rehost their lessons. Some OpenLearn pages offer official course-file downloads with licensing and third-party-material notices; use the options on the provider page.

## Validation and migrations

```sh
cd backend
.venv/bin/python -m pytest -q
.venv/bin/ruff check src tests server.py
.venv/bin/alembic upgrade head
.venv/bin/alembic revision --autogenerate -m "Describe schema change"
```

Review generated migrations before applying them. Run a single API worker for the local/demo setup. In production, run migrations as a separate release step before starting multiple workers; do not let concurrent workers race startup migrations. The bundled throttle is process-local, so use a shared limiter when scaling.
