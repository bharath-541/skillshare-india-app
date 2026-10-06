import time
import uuid

from fastapi import Depends, HTTPException, Response
from sqlalchemy import delete, select
from sqlalchemy.orm import Session

from ..config.database import get_db
from ..middlewares.auth import (
    DUMMY_HASH,
    bearer,
    current_user,
    issue_session,
    passwords,
    token_hash,
)
from ..models.orm import LoginSession, User
from ..models.schemas import Login, Register


def register(body: Register, db: Session = Depends(get_db)):
    email = str(body.email).lower()
    if db.scalar(select(User).where(User.email == email)):
        raise HTTPException(409, "An account with this email already exists.")
    user = User(
        id=str(uuid.uuid4()),
        email=email,
        name=body.name,
        password_hash=passwords.hash(body.password),
        created_at=time.time(),
    )
    db.add(user)
    db.flush()
    return issue_session(db, user)


def login(body: Login, db: Session = Depends(get_db)):
    user = db.scalar(select(User).where(User.email == str(body.email).lower()))
    valid = passwords.verify(body.password, user.password_hash if user else DUMMY_HASH)
    if user is None or not valid:
        raise HTTPException(401, "Email or password is incorrect.")
    return issue_session(db, user)


def logout(
    credentials=Depends(bearer),
    user=Depends(current_user),
    db: Session = Depends(get_db),
):
    db.execute(
        delete(LoginSession).where(LoginSession.token_hash == token_hash(credentials.credentials))
    )
    db.commit()
    return Response(status_code=204)
