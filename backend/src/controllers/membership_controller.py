import time

from fastapi import Depends, HTTPException, Response
from sqlalchemy import delete, func, select, update
from sqlalchemy.orm import Session

from ..config.database import get_db
from ..middlewares.auth import current_user
from ..models.orm import TeamMember, User
from ..models.schemas import MemberInput


def trial(user=Depends(current_user), db: Session = Depends(get_db)):
    db.execute(
        update(User)
        .where(User.id == user.id, User.trial_started.is_(None))
        .values(trial_started=time.time())
    )
    db.commit()
    return {"started": True}


def add_member(body: MemberInput, user=Depends(current_user), db: Session = Depends(get_db)):
    db.execute(update(User).where(User.id == user.id).values(name=User.name))
    db.refresh(user)
    if user.plan != "Team" or not user.plan_expires or user.plan_expires <= time.time():
        raise HTTPException(403, "Only the Team owner can manage seats.")
    member = db.scalar(select(User).where(User.email == str(body.email).lower()))
    if member is None:
        raise HTTPException(404, "Ask this creator to register first, then add their email.")
    if member.id == user.id or db.scalar(
        select(TeamMember).where(TeamMember.member_id == member.id)
    ):
        raise HTTPException(409, "This creator already belongs to a team.")
    if (
        db.scalar(
            select(func.count()).select_from(TeamMember).where(TeamMember.owner_id == user.id)
        )
        >= 4
    ):
        raise HTTPException(409, "All five team seats are in use.")
    db.add(TeamMember(owner_id=user.id, member_id=member.id))
    db.commit()
    return {"added": True}


def remove_member(email: str, user=Depends(current_user), db: Session = Depends(get_db)):
    member = db.scalar(select(User).where(User.email == email.lower()))
    if member:
        db.execute(
            delete(TeamMember).where(
                TeamMember.owner_id == user.id, TeamMember.member_id == member.id
            )
        )
    db.commit()
    return Response(status_code=204)
