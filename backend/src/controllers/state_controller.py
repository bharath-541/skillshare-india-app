import time
from collections import defaultdict
from datetime import datetime, timezone

from fastapi import Depends
from sqlalchemy import case, func, select
from sqlalchemy.orm import Session, defer

from ..config.database import engine, get_db, settings
from ..middlewares.auth import optional_user, profile
from ..models.orm import (
    Booking,
    Comment,
    Completion,
    Course,
    Enrollment,
    Like,
    Project,
    Saved,
    TeamMember,
    User,
    Workshop,
)
from ..utils.access import has_access
from .course_controller import catalog


def health(db: Session = Depends(get_db)):
    db.execute(select(1))
    return {"status": "ok", "database": engine.dialect.name}


def state(user=Depends(optional_user), db: Session = Depends(get_db)):
    uid = user.id if user else None
    rows = db.execute(
        select(Project, case((Project.uploaded.is_(True), ""), else_=Project.image))
        .options(defer(Project.image))
        .order_by(Project.created_at.desc())
        .limit(50)
    ).all()
    projects = [row[0] for row in rows]
    covers = {row[0].id: row[1] for row in rows}
    ids = [p.id for p in projects]
    counts = dict(
        db.execute(
            select(Like.project_id, func.count())
            .where(Like.project_id.in_(ids))
            .group_by(Like.project_id)
        ).all()
    )
    likes = set(db.scalars(select(Like.project_id).where(Like.user_id == uid))) if user else set()
    comments = defaultdict(list)
    for pid, name, text in db.execute(
        select(Comment.project_id, User.name, Comment.text)
        .join(User, User.id == Comment.user_id)
        .where(Comment.project_id.in_(ids))
        .order_by(Comment.created_at)
    ):
        comments[pid].append(f"{name}: {text}")
    names = dict(
        db.execute(
            select(User.id, User.name).where(User.id.in_([p.user_id for p in projects]))
        ).all()
    )
    completion = defaultdict(list)
    if user:
        for c in db.scalars(select(Completion).where(Completion.user_id == uid)):
            completion[c.course_id].append(c.chapter)
    members = [f"{user.name} • Team owner"] if user else []
    if user:
        members += list(
            db.scalars(
                select(User.email)
                .join(TeamMember, User.id == TeamMember.member_id)
                .where(TeamMember.owner_id == uid)
            )
        )
    return {
        "user": profile(user) if user else None,
        "courses": catalog(db),
        "saved": list(db.scalars(select(Saved.course_id).where(Saved.user_id == uid)))
        if user
        else [],
        "enrolled": list(db.scalars(select(Enrollment.course_id).where(Enrollment.user_id == uid)))
        if user
        else [],
        "completed": completion,
        "bookings": list(db.scalars(select(Booking.workshop_id).where(Booking.user_id == uid)))
        if user
        else [],
        "projects": [
            {
                "id": p.id,
                "title": p.title,
                "author": names[p.user_id],
                "mine": p.user_id == uid,
                "courseId": p.course_id,
                "description": p.description,
                "image": f"/api/projects/{p.id}/image" if p.uploaded else covers[p.id],
                "uploaded": p.uploaded,
                "likes": counts.get(p.id, 0),
                "liked": p.id in likes,
                "comments": comments[p.id],
            }
            for p in projects
        ],
        "workshops": [
            {
                **w.data,
                "date": datetime.fromtimestamp(w.starts_at, timezone.utc).isoformat(),
                "seats": w.capacity - w.booked,
            }
            for w in db.scalars(select(Workshop).order_by(Workshop.starts_at))
        ],
        "trialStarted": datetime.fromtimestamp(user.trial_started, timezone.utc).isoformat()
        if user and user.trial_started
        else None,
        "plan": user.plan
        if user and user.plan_expires and (user.plan_expires > time.time())
        else None,
        "planExpires": datetime.fromtimestamp(user.plan_expires, timezone.utc).isoformat()
        if user and user.plan_expires
        else None,
        "hasAccess": has_access(db, user) if user else False,
        "paymentsConfigured": settings.razorpay_key_id.startswith("rzp_test_")
        and bool(settings.razorpay_key_secret.get_secret_value()),
        "members": members,
        "teacherCourses": [
            {
                "id": c.id,
                **{
                    k: str(v)
                    for k, v in c.data.items()
                    if k in ("title", "category", "level", "description")
                },
                "status": "Published" if c.published else "Draft",
            }
            for c in db.scalars(select(Course).where(Course.owner_id == uid))
        ]
        if user
        else [],
    }
