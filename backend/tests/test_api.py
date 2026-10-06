import base64
import hashlib
import hmac
import io
import json
import time
from concurrent.futures import ThreadPoolExecutor

import pytest
from PIL import Image
from pydantic import SecretStr
from sqlalchemy import select

from src.config.database import settings
from src.controllers.payment_controller import gateway
from src.middlewares.auth import token_hash
from src.models.orm import LoginSession, User, Workshop
from tests.conftest import register


def test_accounts_sessions_and_user_isolation(setup):
    client, factory = setup
    one, uid = register(client)
    two, _ = register(client, "Mira", "mira@example.com")
    assert client.put("/api/courses/brand/saved", headers=one).status_code == 200
    assert client.get("/api/state", headers=one).json()["saved"] == ["brand"]
    assert client.get("/api/state", headers=two).json()["saved"] == []
    assert client.put("/api/courses/brand/saved").status_code == 401
    assert (
        client.post(
            "/api/auth/register",
            json={
                "name": "Duplicate",
                "email": "AARAV@example.com",
                "password": "Strong password 123!",
            },
        ).status_code
        == 409
    )
    with factory() as db:
        user = db.get(User, uid)
        assert user.password_hash.startswith("$argon2")
        raw = one["Authorization"].split()[1]
        assert db.get(LoginSession, token_hash(raw)) is not None
        assert db.get(LoginSession, raw) is None
    assert client.post("/api/auth/logout", headers=one).status_code == 204
    assert client.get("/api/state", headers=one).status_code == 401
    result = client.post(
        "/api/auth/login", json={"email": "aarav@example.com", "password": "Strong password 123!"}
    )
    assert result.status_code == 200
    assert (
        client.post(
            "/api/auth/login", json={"email": "aarav@example.com", "password": "Wrong password!"}
        ).status_code
        == 401
    )


def test_trial_progress_survives_new_session_and_cannot_restart(setup):
    client, factory = setup
    headers, uid = register(client)
    assert client.put("/api/courses/brand/enrollment", headers=headers).status_code == 403
    assert client.post("/api/membership/trial", headers=headers).status_code == 200
    for _ in range(2):
        assert (
            client.put("/api/courses/brand/chapters/0/completion", headers=headers).status_code
            == 200
        )
    assert (
        client.put("/api/courses/brand/chapters/99/completion", headers=headers).status_code == 422
    )
    state = client.get("/api/state", headers=headers).json()
    assert state["completed"] == {"brand": [0]}
    assert state["enrolled"] == ["brand"]
    with factory() as db:
        db.get(User, uid).trial_started = time.time() - 8 * 86400
        db.commit()
    client.post("/api/membership/trial", headers=headers)
    assert client.get("/api/state", headers=headers).json()["hasAccess"] is False
    assert (
        client.put("/api/courses/brand/chapters/1/completion", headers=headers).status_code == 403
    )
    assert (
        client.put("/api/membership/plan", headers=headers, json={"plan": "Team"}).status_code
        == 404
    )
    new = client.post(
        "/api/auth/login", json={"email": "aarav@example.com", "password": "Strong password 123!"}
    ).json()
    assert client.get("/api/state", headers={"Authorization": "Bearer " + new["token"]}).json()[
        "completed"
    ] == {"brand": [0]}


def test_shared_projects_feedback_likes_and_validated_images(setup):
    client, _ = setup
    one, _ = register(client)
    two, _ = register(client, "Mira", "mira@example.com")
    payload = {
        "courseId": "brand",
        "title": "Cafe identity",
        "description": "My typography and colour studies for a small cafe.",
    }
    assert client.post("/api/projects", headers=one, json=payload).status_code == 403
    client.post("/api/membership/trial", headers=one)
    image = io.BytesIO()
    Image.new("RGB", (12, 12), "#00DDA3").save(image, format="PNG")
    result = client.post(
        "/api/projects",
        headers=one,
        json={**payload, "uploaded": True, "image": base64.b64encode(image.getvalue()).decode()},
    )


    assert result.status_code == 201
    pid = result.json()["id"]
    for _ in range(2):
        assert client.put(f"/api/projects/{pid}/like", headers=two).status_code == 200
    assert (
        client.post(
            f"/api/projects/{pid}/comments",
            headers=two,
            json={"text": "The colour contrast works well."},
        ).status_code
        == 201
    )
    project = client.get("/api/state", headers=two).json()["projects"][0]
    assert project["author"] == "Aarav" and project["mine"] is False
    assert project["likes"] == 1 and project["liked"] is True
    assert project["comments"] == ["Mira: The colour contrast works well."]
    assert client.get(project["image"]).headers["content-type"] == "image/png"
    assert (
        client.post(
            "/api/projects",
            headers=one,
            json={**payload, "uploaded": True, "image": base64.b64encode(b"not an image").decode()},
        ).status_code
        == 422
    )
    assert (
        client.post(
            "/api/projects", headers=one, json={**payload, "author": "Someone else"}
        ).status_code
        == 422
    )

def test_free_provider_course_accepts_peer_project_without_paid_membership(setup):
    client, _ = setup
    learner, _ = register(client)
    course = client.get("/api/courses").json()
    assert any(item["id"] == "free_canva_design" for item in course)
    result = client.post(
        "/api/projects",
        headers=learner,
        json={
            "courseId": "free_canva_design",
            "title": "Cafe moodboard",
            "description": "A color and typography moodboard for a neighborhood cafe.",
        },
    )
    assert result.status_code == 201, result.text
    assert client.get("/api/state", headers=learner).json()["hasAccess"] is False


def test_booking_capacity_concurrent_and_cancellation(setup):
    client, factory = setup
    one, _ = register(client)
    two, _ = register(client, "Mira", "mira@example.com")
    for h in (one, two):
        client.post("/api/membership/trial", headers=h)
    with factory() as db:
        db.get(Workshop, "w1").capacity = 1
        db.commit()
    with ThreadPoolExecutor(2) as pool:
        statuses = list(
            pool.map(
                lambda h: client.put("/api/workshops/w1/booking", headers=h).status_code, [one, two]
            )
        )
    assert sorted(statuses) == [200, 409]
    winner, loser = (one, two) if statuses[0] == 200 else (two, one)
    assert client.get("/api/state").json()["workshops"][0]["seats"] == 0
    assert client.put("/api/workshops/w1/booking", headers=winner).status_code == 200
    assert client.delete("/api/workshops/w1/booking", headers=winner).status_code == 204
    assert client.delete("/api/workshops/w1/booking", headers=winner).status_code == 204
    assert client.put("/api/workshops/w1/booking", headers=loser).status_code == 200


def test_teacher_ownership_publish_and_real_analytics(setup):
    client, _ = setup
    teacher, _ = register(client)
    student, _ = register(client, "Mira", "mira@example.com")
    body = {
        "title": "Creative colour practice",
        "description": "Make a visual identity for an independent cafe.",
        "category": "Design",
        "level": "Beginner",
    }
    draft = client.post("/api/teacher/courses", headers=teacher, json=body)
    assert draft.status_code == 201
    cid = draft.json()["id"]
    assert client.get(f"/api/teacher/courses/{cid}", headers=teacher).json()["title"] == body["title"]
    assert client.get(f"/api/teacher/courses/{cid}", headers=student).status_code == 404
    assert cid not in [c["id"] for c in client.get("/api/courses").json()]
    assert client.post(f"/api/teacher/courses/{cid}/publish", headers=student).status_code == 404
    assert client.post(f"/api/teacher/courses/{cid}/publish", headers=teacher).status_code == 422
    body["lessons"] = [
        {
            "title": "Find your colour palette",
            "minutes": 10,
            "videoUrl": "https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4",
        }
    ]
    assert client.put(f"/api/teacher/courses/{cid}", headers=teacher, json=body).status_code == 200
    assert client.post(f"/api/teacher/courses/{cid}/publish", headers=teacher).status_code == 200
    client.post("/api/membership/trial", headers=student)
    client.put(f"/api/courses/{cid}/chapters/0/completion", headers=student)
    assert client.get("/api/teacher/analytics", headers=teacher).json() == {
        "students": 1,
        "projects": 0,
        "completedChapters": 1,
        "courses": 1,
    }


@pytest.fixture
def provider(monkeypatch):
    monkeypatch.setattr(settings, "razorpay_key_id", "rzp_test_fixture")
    monkeypatch.setattr(settings, "razorpay_key_secret", SecretStr("fixture-secret"))
    monkeypatch.setattr(settings, "razorpay_webhook_secret", SecretStr("webhook-fixture"))
    orders, payments = {}, {}

    def request(method, path, body=None):
        if method == "POST" and path == "/orders":
            oid = "order_test" + str(len(orders))
            orders[oid] = {"id": oid, **body}
            return orders[oid]
        if path.startswith("/payments/"):
            return payments[path.rsplit("/", 1)[1]]
        if path.startswith("/orders/"):
            oid = path.split("/")[2]
            return {"items": [p for p in payments.values() if p["order_id"] == oid]}
        raise AssertionError(path)

    monkeypatch.setattr(gateway, "request", request)
    return orders, payments


def verification(order_id, payment_id):
    signature = hmac.new(
        b"fixture-secret", f"{order_id}|{payment_id}".encode(), hashlib.sha256
    ).hexdigest()
    return {"orderId": order_id, "paymentId": payment_id, "signature": signature}


def captured(provider, order, pid="pay_test123"):
    _, payments = provider
    payments[pid] = {
        "id": pid,
        "order_id": order["orderId"],
        "amount": order["amount"],
        "currency": "INR",
        "status": "captured",
        "captured": True,
        "amount_refunded": 0,
    }
    return verification(order["orderId"], pid)


def test_missing_keys_and_price_tampering_do_not_grant_access(setup, monkeypatch):
    monkeypatch.setattr(settings, "razorpay_key_id", "")
    monkeypatch.setattr(settings, "razorpay_key_secret", SecretStr(""))
    client, _ = setup
    headers, _ = register(client)
    assert (
        client.post("/api/payments/orders", headers=headers, json={"plan": "Monthly"}).status_code
        == 503
    )
    assert (
        client.post(
            "/api/payments/orders", headers=headers, json={"plan": "Monthly", "amount": 1}
        ).status_code
        == 422
    )
    assert client.get("/api/state", headers=headers).json()["hasAccess"] is False


def test_verified_payment_owner_amount_capture_and_idempotency(setup, provider):
    client, factory = setup
    one, uid = register(client)
    two, _ = register(client, "Mira", "mira@example.com")
    order = client.post("/api/payments/orders", headers=one, json={"plan": "Monthly"}).json()
    assert order["amount"] == 79900 and order["mode"] == "test"
    assert "secret" not in json.dumps(order)
    body = captured(provider, order)
    assert client.post("/api/payments/verify", headers=two, json=body).status_code == 404
    assert (
        client.post(
            "/api/payments/verify", headers=one, json={**body, "signature": "0" * 64}
        ).status_code
        == 400
    )
    payment = provider[1][body["paymentId"]]
    payment["amount"] = 1
    assert client.post("/api/payments/verify", headers=one, json=body).status_code == 400
    payment.update(amount=79900, status="authorized", captured=False)
    assert client.post("/api/payments/verify", headers=one, json=body).status_code == 409
    assert client.get("/api/state", headers=one).json()["hasAccess"] is False
    payment.update(status="captured", captured=True)
    assert client.post("/api/payments/verify", headers=one, json=body).status_code == 200
    with factory() as db:
        expiry = db.get(User, uid).plan_expires
    assert client.post("/api/payments/verify", headers=one, json=body).status_code == 200
    with factory() as db:
        assert db.get(User, uid).plan_expires == expiry
    assert client.get("/api/state", headers=one).json()["plan"] == "Monthly"
    assert client.get("/api/payments/history", headers=two).json() == []


def test_webhook_signature_replay_and_lost_callback_recovery(setup, provider):
    client, factory = setup
    headers, uid = register(client)
    order = client.post("/api/payments/orders", headers=headers, json={"plan": "Annual"}).json()
    body = captured(provider, order)
    raw = json.dumps(
        {
            "event": "payment.captured",
            "payload": {"payment": {"entity": provider[1][body["paymentId"]]}},
        }
    ).encode()
    assert (
        client.post(
            "/api/payments/webhook", content=raw, headers={"x-razorpay-signature": "invalid"}
        ).status_code
        == 400
    )
    signature = hmac.new(b"webhook-fixture", raw, hashlib.sha256).hexdigest()
    assert (
        client.post(
            "/api/payments/webhook", content=raw, headers={"x-razorpay-signature": signature}
        ).status_code
        == 200
    )
    with factory() as db:
        expiry = db.get(User, uid).plan_expires
    assert (
        client.post(
            "/api/payments/webhook", content=raw, headers={"x-razorpay-signature": signature}
        ).status_code
        == 200
    )
    assert (
        client.post(f"/api/payments/orders/{order['id']}/reconcile", headers=headers).json()[
            "status"
        ]
        == "paid"
    )
    with factory() as db:
        assert db.get(User, uid).plan_expires == expiry
    # Another captured payment is recoverable even if its checkout callback never arrived.
    second = client.post("/api/payments/orders", headers=headers, json={"plan": "Monthly"}).json()
    captured(provider, second, "pay_recover123")
    assert (
        client.post(f"/api/payments/orders/{second['id']}/reconcile", headers=headers).json()[
            "status"
        ]
        == "paid"
    )


def test_team_seats_share_access_and_owner_cannot_be_removed(setup, provider):
    client, _ = setup
    owner, _ = register(client)
    people = [register(client, f"Creator {i}", f"creator{i}@example.com")[0] for i in range(5)]
    order = client.post("/api/payments/orders", headers=owner, json={"plan": "Team"}).json()
    assert (
        client.post(
            "/api/payments/verify", headers=owner, json=captured(provider, order)
        ).status_code
        == 200
    )
    for i in range(4):
        assert (
            client.post(
                "/api/team/members", headers=owner, json={"email": f"creator{i}@example.com"}
            ).status_code
            == 201
        )
    assert (
        client.post(
            "/api/team/members", headers=owner, json={"email": "creator4@example.com"}
        ).status_code
        == 409
    )
    assert client.get("/api/state", headers=people[0]).json()["hasAccess"] is True
    assert (
        client.post(
            "/api/team/members", headers=people[0], json={"email": "creator4@example.com"}
        ).status_code
        == 403
    )
    client.delete("/api/team/members/aarav@example.com", headers=owner)
    assert len(client.get("/api/state", headers=owner).json()["members"]) == 5
    assert client.delete("/api/team/members/creator0@example.com", headers=owner).status_code == 204
    assert client.get("/api/state", headers=people[0]).json()["hasAccess"] is False


def test_cors_payload_limit_and_expired_session(setup):
    client, factory = setup
    headers, _ = register(client)
    preflight = client.options(
        "/api/state",
        headers={"Origin": "http://127.0.0.1:5080", "Access-Control-Request-Method": "GET"},
    )
    assert preflight.headers["access-control-allow-origin"] == "http://127.0.0.1:5080"
    assert (
        "access-control-allow-origin"
        not in client.get("/api/state", headers={"Origin": "https://unknown.example"}).headers
    )
    assert (
        client.post("/api/projects", content=b"x" * (1024 * 1024 + 1), headers=headers).status_code
        == 413
    )
    with factory() as db:
        session = db.scalar(select(LoginSession))
        session.expires_at = time.time() - 1
        db.commit()
    assert client.get("/api/state", headers=headers).status_code == 401
