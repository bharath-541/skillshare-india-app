import time

from fastapi import Depends, HTTPException, Response
from sqlalchemy import delete, func, select
from sqlalchemy.orm import Session

from ..config.database import get_db
from ..middlewares.auth import current_user
from ..models.orm import Completion, Course, Enrollment, Saved
from ..utils.access import published_course, require_access


def catalog(db: Session = Depends(get_db)):
    counts = dict(
        db.execute(select(Enrollment.course_id, func.count()).group_by(Enrollment.course_id)).all()
    )
    return [
        {**c.data, "students": counts.get(c.id, 0)}
        for c in db.scalars(select(Course).where(Course.published.is_(True)))
    ]


def save_course(course_id: str, user=Depends(current_user), db: Session = Depends(get_db)):
    published_course(db, course_id)
    if db.get(Saved, (user.id, course_id)) is None:
        db.add(Saved(user_id=user.id, course_id=course_id))
    db.commit()
    return {"saved": True}


def unsave_course(course_id: str, user=Depends(current_user), db: Session = Depends(get_db)):
    db.execute(delete(Saved).where(Saved.user_id == user.id, Saved.course_id == course_id))
    db.commit()
    return Response(status_code=204)


def enroll(course_id: str, user=Depends(current_user), db: Session = Depends(get_db)):
    published_course(db, course_id)
    require_access(db, user)
    if db.get(Enrollment, (user.id, course_id)) is None:
        db.add(Enrollment(user_id=user.id, course_id=course_id))
    db.commit()
    return {"enrolled": True}


def complete(
    course_id: str,
    chapter: int,
    user=Depends(current_user),
    db: Session = Depends(get_db),
):
    course = published_course(db, course_id)
    require_access(db, user)
    if chapter < 0 or chapter >= len(course.data["lessons"]):
        raise HTTPException(422, "Invalid chapter.")
    if db.get(Enrollment, (user.id, course_id)) is None:
        db.add(Enrollment(user_id=user.id, course_id=course_id))
    if db.get(Completion, (user.id, course_id, chapter)) is None:
        db.add(
            Completion(
                user_id=user.id,
                course_id=course_id,
                chapter=chapter,
                completed_at=time.time(),
            )
        )
    db.commit()
    return {"completed": True}
