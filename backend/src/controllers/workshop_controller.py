import time

from fastapi import Depends, HTTPException, Response
from sqlalchemy import delete, update
from sqlalchemy.orm import Session

from ..config.database import get_db
from ..middlewares.auth import current_user
from ..models.orm import Booking, Workshop
from ..utils.access import require_access


def book(workshop_id: str, user=Depends(current_user), db: Session = Depends(get_db)):
    require_access(db, user)
    if db.get(Booking, (user.id, workshop_id)):
        return {"booked": True}
    changed = db.execute(
        update(Workshop)
        .where(
            Workshop.id == workshop_id,
            Workshop.starts_at > time.time(),
            Workshop.booked < Workshop.capacity,
        )
        .values(booked=Workshop.booked + 1)
    ).rowcount
    if not changed:
        raise HTTPException(409, "Workshop is full, ended, or unavailable.")
    db.add(Booking(user_id=user.id, workshop_id=workshop_id))
    db.commit()
    return {"booked": True}


def cancel_booking(workshop_id: str, user=Depends(current_user), db: Session = Depends(get_db)):
    changed = db.execute(
        delete(Booking).where(Booking.user_id == user.id, Booking.workshop_id == workshop_id)
    ).rowcount
    if changed:
        db.execute(
            update(Workshop).where(Workshop.id == workshop_id).values(booked=Workshop.booked - 1)
        )
    db.commit()
    return Response(status_code=204)
