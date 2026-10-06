import hashlib
import secrets
import time
from collections import defaultdict, deque
from threading import Lock

from fastapi import Depends, HTTPException, Request
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from pwdlib import PasswordHash
from sqlalchemy import delete
from sqlalchemy.orm import Session

from ..config.database import get_db, settings
from ..models.orm import LoginSession, User

passwords = PasswordHash.recommended()
DUMMY_HASH = passwords.hash(secrets.token_urlsafe(32))
bearer = HTTPBearer(auto_error=False)
attempts = defaultdict(deque)
rate_lock = Lock()


def auth_limit(request: Request):
    key = request.client.host if request.client else "unknown"
    now = time.monotonic()
    with rate_lock:
        for old in list(attempts):
            if not attempts[old] or attempts[old][-1] < now - 60:
                del attempts[old]
        queue = attempts[key]
        while queue and queue[0] < now - 60:
            queue.popleft()
        if len(queue) >= 15:
            raise HTTPException(
                429,
                "Too many sign-in attempts. Try again in a minute.",
                headers={"Retry-After": "60"},
            )
        queue.append(now)


def token_hash(token):
    return hashlib.sha256(token.encode()).hexdigest()


def optional_user(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer),
    db: Session = Depends(get_db),
):
    if credentials is None:
        return None
    session = db.get(LoginSession, token_hash(credentials.credentials))
    if session is None or session.expires_at <= time.time():
        raise HTTPException(
            401,
            "Your session expired. Sign in again.",
            headers={"WWW-Authenticate": "Bearer"},
        )
    return db.get(User, session.user_id)


def current_user(user=Depends(optional_user)):
    if user is None:
        raise HTTPException(
            401,
            "Sign in to save your activity.",
            headers={"WWW-Authenticate": "Bearer"},
        )
    return user


def profile(user):
    return {"id": user.id, "name": user.name, "email": user.email, "role": user.role}


def issue_session(db, user):
    token = secrets.token_urlsafe(48)
    db.execute(delete(LoginSession).where(LoginSession.expires_at < time.time()))
    db.add(
        LoginSession(
            token_hash=token_hash(token),
            user_id=user.id,
            expires_at=time.time() + settings.session_days * 86400,
        )
    )
    db.commit()
    return {"token": token, "user": profile(user)}
