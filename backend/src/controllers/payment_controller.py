"""Razorpay test payments. Provider credentials never leave the server."""

import hashlib
import hmac
import time
import uuid
from datetime import datetime, timezone

import httpx
from fastapi import Depends, HTTPException, Request
from pydantic import Field
from sqlalchemy import select, update
from sqlalchemy.orm import Session
from starlette.concurrency import run_in_threadpool

from ..config.database import get_db, settings
from ..middlewares.auth import current_user
from ..models.orm import PaymentOrder, User
from ..models.schemas import Input, PlanInput

PRICES = {"Monthly": (79900, 30), "Annual": (499900, 365), "Team": (299900, 30)}


class VerifyInput(Input):
    orderId: str = Field(min_length=6, max_length=100)
    paymentId: str = Field(min_length=6, max_length=100)
    signature: str = Field(pattern="^[a-fA-F0-9]{64}$")


class Gateway:
    def request(self, method, path, body=None):
        if (
            not settings.razorpay_key_id.startswith("rzp_test_")
            or not settings.razorpay_key_secret.get_secret_value()
        ):
            raise HTTPException(503, "Razorpay test keys are not configured on the backend yet.")
        try:
            with httpx.Client(timeout=15) as client:
                response = client.request(
                    method,
                    "https://api.razorpay.com/v1" + path,
                    auth=(
                        settings.razorpay_key_id,
                        settings.razorpay_key_secret.get_secret_value(),
                    ),
                    json=body,
                )
                response.raise_for_status()
                return response.json()
        except (httpx.HTTPError, ValueError):
            raise HTTPException(
                502,
                "Razorpay could not process this request. Check the test keys or try again.",
            ) from None


gateway = Gateway()


def finalize(db, order, payment):
    if (
        payment.get("order_id") != order.razorpay_order_id
        or payment.get("amount") != order.amount
        or payment.get("currency") != order.currency
    ):
        raise HTTPException(400, "Payment does not match this order.")
    if payment.get("status") != "captured" or payment.get("captured") is not True:
        raise HTTPException(
            409, "Payment is not captured yet. Use Check payment status in Membership."
        )
    if payment.get("amount_refunded", 0) != 0:
        raise HTTPException(409, "This payment has been refunded.")
    changed = db.execute(
        update(PaymentOrder)
        .where(PaymentOrder.id == order.id, PaymentOrder.status != "paid")
        .values(status="paid", payment_id=payment["id"], paid_at=time.time())
    ).rowcount
    if changed:
        db.execute(update(User).where(User.id == order.user_id).values(name=User.name))
        user = db.get(User, order.user_id)
        db.refresh(user)
        start = max(time.time(), user.plan_expires or 0) if user.plan == order.plan else time.time()
        user.plan, user.plan_expires = (
            order.plan,
            start + PRICES[order.plan][1] * 86400,
        )
    db.commit()
    return {"status": "paid", "plan": order.plan, "paymentId": payment["id"]}


def create_order(body: PlanInput, user=Depends(current_user), db: Session = Depends(get_db)):
    amount, _ = PRICES[body.plan]
    oid = str(uuid.uuid4())
    remote = gateway.request(
        "POST",
        "/orders",
        {
            "amount": amount,
            "currency": "INR",
            "receipt": oid,
            "notes": {"plan": body.plan, "user_id": user.id},
        },
    )
    if (
        not isinstance(remote.get("id"), str)
        or remote.get("amount") != amount
        or remote.get("currency") != "INR"
    ):
        raise HTTPException(502, "Razorpay returned an unexpected order.")
    order = PaymentOrder(
        id=oid,
        user_id=user.id,
        razorpay_order_id=remote["id"],
        plan=body.plan,
        amount=amount,
        currency="INR",
        status="created",
        created_at=time.time(),
    )
    db.add(order)
    db.commit()
    return {
        "id": oid,
        "orderId": remote["id"],
        "keyId": settings.razorpay_key_id,
        "amount": amount,
        "currency": "INR",
        "plan": body.plan,
        "mode": "test",
    }


def verify(body: VerifyInput, user=Depends(current_user), db: Session = Depends(get_db)):
    order = db.scalar(
        select(PaymentOrder).where(
            PaymentOrder.razorpay_order_id == body.orderId,
            PaymentOrder.user_id == user.id,
        )
    )
    if order is None:
        raise HTTPException(404, "Your payment order was not found.")
    expected = hmac.new(
        settings.razorpay_key_secret.get_secret_value().encode(),
        f"{order.razorpay_order_id}|{body.paymentId}".encode(),
        hashlib.sha256,
    ).hexdigest()
    if not hmac.compare_digest(expected, body.signature.lower()):
        raise HTTPException(400, "Payment signature is invalid. Access has not been activated.")
    payment = gateway.request("GET", "/payments/" + body.paymentId)
    if payment.get("id") != body.paymentId:
        raise HTTPException(400, "Payment identifier does not match.")
    return finalize(db, order, payment)


def history(user=Depends(current_user), db: Session = Depends(get_db)):
    return [
        {
            "id": o.id,
            "orderId": o.razorpay_order_id,
            "paymentId": o.payment_id,
            "plan": o.plan,
            "amount": o.amount,
            "currency": o.currency,
            "status": o.status,
            "date": datetime.fromtimestamp(o.created_at, timezone.utc).isoformat(),
        }
        for o in db.scalars(
            select(PaymentOrder)
            .where(PaymentOrder.user_id == user.id)
            .order_by(PaymentOrder.created_at.desc())
            .limit(50)
        )
    ]


def reconcile(order_id: str, user=Depends(current_user), db: Session = Depends(get_db)):
    order = db.scalar(
        select(PaymentOrder).where(PaymentOrder.id == order_id, PaymentOrder.user_id == user.id)
    )
    if order is None:
        raise HTTPException(404, "Your order was not found.")
    if order.status == "paid":
        return {"status": "paid", "plan": order.plan}
    data = gateway.request("GET", f"/orders/{order.razorpay_order_id}/payments")
    for payment in data.get("items", []):
        if payment.get("status") == "captured":
            return finalize(db, order, payment)
    return {
        "status": "pending",
        "message": "No captured payment yet. Cancelled or failed payments do not activate access.",
    }


async def webhook(request: Request, db: Session = Depends(get_db)):
    raw = await request.body()
    secret = settings.razorpay_webhook_secret.get_secret_value()
    if not secret:
        raise HTTPException(503, "Webhook secret is not configured.")
    expected = hmac.new(secret.encode(), raw, hashlib.sha256).hexdigest()
    if not hmac.compare_digest(expected, request.headers.get("x-razorpay-signature", "")):
        raise HTTPException(400, "Invalid webhook signature.")
    try:
        data = await request.json()
        payment = data.get("payload", {}).get("payment", {}).get("entity", {})
        order_id = payment.get("order_id")
    except (ValueError, AttributeError):
        raise HTTPException(400, "Invalid webhook payload.") from None
    order = db.scalar(select(PaymentOrder).where(PaymentOrder.razorpay_order_id == order_id))
    if order and data.get("event") in ("payment.captured", "order.paid"):
        verified = await run_in_threadpool(
            gateway.request, "GET", "/payments/" + payment.get("id", "")
        )
        finalize(db, order, verified)
    elif order and data.get("event") == "payment.failed":
        db.execute(
            update(PaymentOrder)
            .where(PaymentOrder.id == order.id, PaymentOrder.status != "paid")
            .values(status="failed")
        )
        db.commit()
    return {"received": True}
